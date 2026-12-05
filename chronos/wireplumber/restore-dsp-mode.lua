-- Switch audio devices back to DSP mode once a passthrough stream has gone.
--
-- A passthrough link (e.g. DSD via pw-dsdplay) puts the device's adapter into
-- passthrough mode, but WirePlumber never switches it back: later PCM links
-- just reconfigure the stream side to match. Clients that link their own ports
-- (e.g. Easy Effects) then find no DSP ports and the device stays silent.

log = Log.open_topic ("s-restore-dsp-mode")

function hasLinks (source, node_id)
  local links_om = source:call ("get-object-manager", "link")
  return links_om:lookup {
    type = "link",
    Constraint { "link.input.node", "=", tostring (node_id) },
  } ~= nil or links_om:lookup {
    type = "link",
    Constraint { "link.output.node", "=", tostring (node_id) },
  } ~= nil
end

function dspFormat (node)
  local positions = {}
  for channel in (node.properties ["audio.position"] or ""):gmatch ("[%w_]+") do
    table.insert (positions, channel)
  end
  if #positions == 0 then
    positions = { "FL", "FR" }
  end

  table.insert (positions, 1, "Spa:Enum:AudioChannel")
  return Pod.Object {
    "Spa:Pod:Object:Param:Format", "Format",
    mediaType = "audio",
    mediaSubtype = "raw",
    format = "F32P",
    channels = #positions - 1,
    position = Pod.Array (positions),
  }
end

SimpleEventHook {
  name = "node/restore-dsp-mode",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "node-state-changed" },
      Constraint { "media.class", "matches", "Audio/*" },
      Constraint { "device.id", "+" },
      Constraint { "event.subject.new-state", "c", "idle", "suspended" },
    },
  },
  execute = function (event)
    local node = event:get_subject ()
    local source = event:get_source ()
    local node_id = node ["bound-id"]

    local si = source:call ("get-object-manager", "session-item"):lookup {
      type = "SiLinkable",
      Constraint { "node.id", "=", tostring (node_id) },
    }
    if si == nil then
      return
    end

    local _, mode = si:get_ports_format ()
    if mode ~= "passthrough" or hasLinks (source, node_id) then
      return
    end

    log:info (node, "passthrough stream gone; restoring DSP mode")
    si:set_ports_format (dspFormat (node), "dsp", function (_, error)
      if error then
        log:warning (node, "failed to restore DSP mode: " .. error)
      else
        source:call ("schedule-rescan", "linking")
      end
    end)
  end
}:register ()
