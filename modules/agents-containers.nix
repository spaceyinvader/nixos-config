{ config, pkgs, lib, ... }:

{
  virtualisation = {
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
    oci-containers = {
      backend = "podman";
      containers = {
        open-webui = {
          image = "ghcr.io/open-webui/open-webui:main";
          autoStart = true;
          ports = [ "3000:8080" ];
          volumes = [
            "/data/containers/open-webui:/app/backend/data"
          ];
          environment = {
            # Connect directly to local llama.cpp OpenAI-compatible server
            OPENAI_API_BASE_URL = "http://host.containers.internal:8080/v1";
            OPENAI_API_KEY = "sk-local-no-key-needed";
            ENABLE_OLLAMA_API = "false";
            WEBUI_AUTH = "true";
          };
          extraOptions = [
            "--add-host=host.containers.internal:host-gateway"
          ];
        };

        n8n = {
          image = "docker.n8n.io/n8nio/n8n:latest";
          autoStart = true;
          ports = [ "5678:5678" ];
          volumes = [
            "/data/containers/n8n:/home/node/.n8n"
          ];
          environment = {
            N8N_HOST = "0.0.0.0";
            N8N_PORT = "5678";
            N8N_PROTOCOL = "http";
            # Allow local HTTP webhooks/calls on your LAN or Tailnet without HTTPS errors
            N8N_SECURE_COOKIE = "false";
            GENERIC_TIMEZONE = "America/Los_Angeles";
          };
          extraOptions = [
            "--add-host=host.containers.internal:host-gateway"
          ];
        };
      };
    };
  };

  systemd.tmpfiles.rules = [
    "d /data/containers 0755 root root -"
    "d /data/containers/open-webui 0755 root root -"
    "d /data/containers/n8n 0775 1000 1000 -"
  ];
}
