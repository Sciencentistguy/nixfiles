-- Switch audio devices back to DSP mode once passthrough streams have gone.
--
-- A passthrough link (e.g. DSD via pw-dsdplay) puts the device's adapter into
-- passthrough mode, but WirePlumber never switches it back: later PCM links
-- just reconfigure the stream side to match. Clients that link their own ports
-- (e.g. Easy Effects) then find no DSP ports and the device stays silent.
--
-- The adapter reports passthrough mode as soon as a switch starts, before its
-- link exists, so only act once no encoded-only stream is left at all; anything
-- earlier would cancel a passthrough switch in progress.

log = Log.open_topic ("s-restore-dsp-mode")

-- let the departing stream's links go before inspecting the devices
RESTORE_DELAY_MS = 500

pending = nil

function hasLinks (links_om, node_id)
  local id = tostring (node_id)
  return links_om:lookup {
    type = "link", Constraint { "link.input.node", "=", id },
  } ~= nil or links_om:lookup {
    type = "link", Constraint { "link.output.node", "=", id },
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

  local channels = #positions
  table.insert (positions, 1, "Spa:Enum:AudioChannel")
  return Pod.Object {
    "Spa:Pod:Object:Param:Format", "Format",
    mediaType = "audio",
    mediaSubtype = "raw",
    format = "F32P",
    channels = channels,
    position = Pod.Array (positions),
  }
end

function restoreDspModes (source)
  local items_om = source:call ("get-object-manager", "session-item")
  local links_om = source:call ("get-object-manager", "link")

  if items_om:lookup {
    type = "SiLinkable", Constraint { "item.node.encoded-only", "=", "true" },
  } ~= nil then
    return
  end

  for si in items_om:iterate {
    type = "SiLinkable", Constraint { "item.node.type", "=", "device" },
  } do
    local node = si:get_associated_proxy ("node")
    local _, mode = si:get_ports_format ()
    if mode == "passthrough" and not hasLinks (links_om, node ["bound-id"]) then
      log:info (node, "no passthrough streams left; restoring DSP mode")
      si:set_ports_format (dspFormat (node), "dsp", function (_, error)
        if error then
          log:warning (node, "failed to restore DSP mode: " .. error)
        else
          source:call ("schedule-rescan", "linking")
        end
      end)
    end
  end
end

SimpleEventHook {
  name = "node/restore-dsp-mode",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "session-item-removed" },
      Constraint { "event.session-item.interface", "=", "linkable" },
      Constraint { "item.node.encoded-only", "=", "true" },
    },
  },
  execute = function (event)
    local source = event:get_source ()
    if pending then
      pending:destroy ()
    end
    pending = Core.timeout_add (RESTORE_DELAY_MS, function ()
      pending = nil
      restoreDspModes (source)
      return false
    end)
  end
}:register ()
