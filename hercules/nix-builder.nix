{
  # Serves builds to chronos, see chronos/remote-builder.nix
  nix.sshServe = {
    enable = true;
    protocol = "ssh-ng";
    write = true;
    # Clients send unsigned inputs, which only trusted users may do
    trusted = true;
    keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMGhgcvByUqH6DfPij5aZyBJMr9JoFQ0Kg0xRw0eivWA root@chronos"
    ];
  };

  nix.settings = {
    # Let one big build, such as the kernel, use all 128 threads. Few jobs, as
    # there is only 64 GiB of RAM
    max-jobs = 2;
    cores = 128;

    # The root disk is small, so collect garbage when builds fill it
    min-free = 10 * 1024 * 1024 * 1024;
    max-free = 30 * 1024 * 1024 * 1024;
  };
}
