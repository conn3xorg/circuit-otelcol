variable "hosts" {
  type        = any
  description = "Hosts to configure: a map of names to addresses, or to host objects with an address and optional host_key, user, port, private_key_file, jump_hosts, os or arch."

  validation {
    condition     = alltrue([for h in var.hosts : contains(["debian", "ubuntu", "rocky", "almalinux", "rhel", "fedora"], try(h.os, "debian"))])
    error_message = "A host object's os must be one of debian, ubuntu, rocky, almalinux, rhel or fedora. CentOS Linux reached end of life on 30 June 2024: use Rocky Linux."
  }

  validation {
    condition     = alltrue([for h in var.hosts : contains(["x86_64", "aarch64", "amd64", "arm64"], try(h.arch, "x86_64"))])
    error_message = "A host object's arch must be x86_64, aarch64, amd64 or arm64."
  }
}

variable "ssh_user" {
  type        = string
  default     = "root"
  description = "User to log in as."
}

variable "ssh_port" {
  type        = number
  default     = 22
  description = "SSH port."
}

variable "ssh_private_key_file" {
  type        = string
  default     = null
  description = "Path to a private key. When null, Conn3x uses the SSH agent."
}

variable "ssh_known_hosts_file" {
  type        = string
  default     = null
  description = "known_hosts file to check host keys against. When null, ~/.ssh/known_hosts."
}

variable "ssh_become" {
  type        = bool
  default     = false
  description = "Run commands as root through sudo."
}

variable "distribution" {
  type        = string
  default     = "otelcol-contrib"
  description = "Collector build to install: \"otelcol-contrib\", with the most receivers and exporters, or \"otelcol\", the smaller core build without journald."

  validation {
    condition     = contains(["otelcol-contrib", "otelcol"], var.distribution)
    error_message = "distribution must be \"otelcol-contrib\" or \"otelcol\"."
  }
}

variable "otelcol_version" {
  type        = string
  default     = "0.167.0"
  nullable    = false
  description = "Collector release to install, without the leading v. Raising it upgrades the collector in place. Null means the default."

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.otelcol_version))
    error_message = "otelcol_version must be a full release, such as \"0.167.0\"."
  }
}

variable "checksums" {
  type        = map(string)
  nullable    = false
  description = "SHA-256 of each package, keyed DISTRIBUTION_ARCH.EXT, from the .sha256 file beside it on the release. Change these with otelcol_version."
  default = {
    "otelcol-contrib_amd64.deb" = "2e4ef4cf8de3249834de36409ea2b58b0acc77910630a1bbc6a60f89ef92f943"
    "otelcol-contrib_amd64.rpm" = "44c166e5bca53bbee80066d3b58d7b6896b431e44ed81cc60ae0a770a35bc9e7"
    "otelcol-contrib_arm64.deb" = "ad0588e2234122f28447cf8c7c536e618f88b06140fbe7b815cefad452a7b598"
    "otelcol-contrib_arm64.rpm" = "764ca7ccde6c1e6fae5aa8ece953bdaaa17f6b7b8b78b8bafe432e2293c5e827"
    "otelcol_amd64.deb"         = "7b55012fa2db37cfa8fd2fbae732876b8b8fac03f2b7884921e417e9b7bea5dd"
    "otelcol_amd64.rpm"         = "b25d706341560914ffce0fb10c9e7b7a79d898391e63907c58d2f3504d2d1cc8"
    "otelcol_arm64.deb"         = "b45327be4a5507d29ecfdb15da79bac68c49c7b18f72ff5bd64a961d31cfcd6e"
    "otelcol_arm64.rpm"         = "5aadd22d1b59b8d4584139d97ce1a109401d4ef0788af9d26da14d1baaa4c44a"
  }

  validation {
    condition     = alltrue([for v in values(var.checksums) : can(regex("^[0-9a-f]{64}$", v))])
    error_message = "Each checksum must be a SHA-256 in lowercase hex."
  }
}

variable "config" {
  type        = any
  default     = null
  description = "The whole collector config as an HCL object, written as YAML, such as { receivers = {...}, exporters = {...}, service = {...} }. Write $${env:NAME} for a value from environment. Replaces the default config. Set this or config_yaml, not both."
}

variable "config_yaml" {
  type        = string
  default     = null
  description = "The whole collector config as a YAML string, written as it is. Replaces the default config. Set this or config, not both."

  validation {
    condition     = var.config_yaml == null || var.config == null
    error_message = "Set config or config_yaml, not both."
  }
}

variable "otlp_endpoint" {
  type        = string
  default     = null
  description = "Where the default config sends everything over OTLP, such as \"https://otlp.example.com\" for http or \"otel-gateway.internal:4317\" for grpc. When null, the default config prints to the debug exporter instead. Not used with config or config_yaml."
}

variable "otlp_protocol" {
  type        = string
  default     = "http"
  description = "OTLP protocol for otlp_endpoint: \"http\" (the otlp_http exporter) or \"grpc\" (the otlp_grpc exporter)."

  validation {
    condition     = contains(["http", "grpc"], var.otlp_protocol)
    error_message = "otlp_protocol must be \"http\" or \"grpc\"."
  }
}

variable "otlp_headers" {
  type        = map(string)
  default     = {}
  description = "Headers the default config sends to otlp_endpoint, such as { Authorization = \"Bearer $${env:OTLP_TOKEN}\" }. They're in the plan and the config, so put secrets in environment and refer to them."
}

variable "debug_exporter" {
  type        = bool
  default     = false
  description = "Also send everything in the default config to the debug exporter, which writes a line per batch to the collector's journal. Always on when otlp_endpoint is null."
}

variable "collection_interval" {
  type        = string
  default     = "60s"
  description = "How often the default config's hostmetrics receiver reads the host, as a duration such as \"30s\"."

  validation {
    condition     = can(regex("^[0-9]+(ms|s|m|h)$", var.collection_interval))
    error_message = "collection_interval must be a duration such as \"30s\" or \"1m\"."
  }
}

variable "environment" {
  type        = map(string)
  default     = null
  ephemeral   = true
  sensitive   = true
  description = "Environment variables for the collector, such as { OTLP_TOKEN = \"...\" }, for the config to read as $${env:OTLP_TOKEN}. Written to /etc/DISTRIBUTION/conn3x.env, mode 0600; it never reaches state or the plan."

  validation {
    condition     = var.environment == null || try(alltrue([for k, v in var.environment : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", k)) && !strcontains(v, "\n")]), false)
    error_message = "environment maps variable names, such as OTLP_TOKEN, to values on one line."
  }
}
