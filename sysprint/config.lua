-- SysPrint configuration
-- When a CLI flag contradicts the config, `config_stronger = true` makes the config win.
-- Fast-mode disables GPU Vram and Temp info.
-- `order` is a list with the block order; an empty list falls back to the default.
-- logo_color sets the color of the info labels (OS:, CPU name:, ...).
-- Logos that contain color flags keep their own colors, so changing logo_color will not repaint them.
-- Use the {d} flag in a logo file to make that part follow logo_color.
-- `snake_case` and `kebab-case` keys are both accepted; the legacy `config.toml` is still read.
-- The file is kept up to date on load: new fields are added automatically. Custom comments may be lost.

logo = "default"
logo_color = "purple"
custom_logo_path = "~/FemboyLogo.txt"
config_stronger = false
fast_mode = false
show_sysprint_start_time = true

order = { "system", "cpu", "gpu", "memory", "other", "disks" }

system = {
    enabled = true,
    header_color_system = "cyan",
    header_name_system = "--- System info ---",
    header_enabled_system = true,
    os_name = true,
    kernel = true,
    arch = false,
    os_version = false,
    init = false,
    host = false,
    user = true,
    uptime = true,
    order_system = { "os-name", "kernel", "os-version", "init", "host", "user", "uptime" },
}

cpu = {
    enabled = true,
    header_color_cpu = "cyan",
    header_name_cpu = "--- CPU info ---",
    header_enabled_cpu = true,
    name = true,
    ghz = false,
    usage = true,
    temp = true,
    cores = false,
    threads = false,
    order_cpu = { "cpu-name", "cpu-ghz", "cpu-usage", "cpu-temp", "cpu-cores", "cpu-threads" },
}

gpu = {
    enabled = true,
    header_color_gpu = "cyan",
    header_name_gpu = "--- GPU info ---",
    header_enabled_gpu = true,
    name = true,
    vram = true,
    temp = true,
    order_gpu = { "gpu-name", "gpu-vram", "gpu-temp" },
}

memory = {
    enabled = true,
    header_color_memory = "cyan",
    header_name_memory = "--- Memory info ---",
    header_enabled_memory = true,
    ram = true,
    ram_used = true,
    ram_total = true,
    swap_used = true,
    swap_total = true,
    swap = false,
    order_memory = { "ram", "swap" },
}

other = {
    enabled = true,
    header_color_other = "cyan",
    header_name_other = "--- Other info ---",
    header_enabled_other = true,
    de = true,
    fetch_info = true,
    wm = false,
    terminal = true,
    shell = true,
    battery = false,
    locale_time = false,
    order_other = { "de", "fetch-info", "wm", "terminal", "shell", "battery", "locale-time" },
}

disks = {
    enabled = true,
    header_color_disk = "cyan",
    header_name_disk = "--- Disks info ---",
    header_enabled_disk = true,
    list = true,
}
