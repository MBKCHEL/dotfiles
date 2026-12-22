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

order = { "system", "other", "gpu", "cpu", "memory", "disks" }

system = {
    enabled = true,
    header_color_system = "red",
    header_name_system = "--- System ---",
    header_enabled_system = true,
    custom_separator_system = {
        host = ":",
        init = ":",
        kernel = ":",
        os_name = ":",
        os_version = ":",
        uptime = ":",
        user = ":",
    },
    os_name = true,
    kernel = true,
    arch = false,
    os_version = false,
    init = false,
    host = false,
    user = true,
    uptime = true,
    order_system = { "os-name", "kernel", "os-version", "init", "host", "user", "uptime" },
    naming_system_opts = {
        arch = "Architecture",
        host = "Host",
        init = "Init",
        kernel = "Kernel",
        os_name = "OS",
        os_version = "OS Version",
        uptime = "Uptime",
        user = "User",
    },
}

cpu = {
    enabled = true,
    header_color_cpu = "red",
    header_name_cpu = "--- CPU ---",
    header_enabled_cpu = true,
    custom_separator_cpu = {
        cpu_cores = ":",
        cpu_ghz = ":",
        cpu_name = ":",
        cpu_temp = ":",
        cpu_threads = ":",
        cpu_usage = ":",
    },
    name = true,
    ghz = false,
    usage = true,
    temp = true,
    cores = false,
    threads = false,
    order_cpu = { "cpu-name", "cpu-ghz", "cpu-temp", "cpu-usage", "cpu-cores", "cpu-threads" },
    naming_cpu_opts = {
        cpu_cores = "Cores",
        cpu_ghz = "GHz",
        cpu_name = "Name",
        cpu_temp = "Temp",
        cpu_threads = "Threads",
        cpu_usage = "Usage",
    },
}

gpu = {
    enabled = true,
    header_color_gpu = "red",
    header_name_gpu = "--- GPU ---",
    header_enabled_gpu = true,
    custom_separator_gpu = {
        gpu_name = ":",
        gpu_temp = ":",
        gpu_vram = ":",
    },
    name = true,
    vram = false,
    temp = true,
    order_gpu = { "gpu-name", "gpu-vram", "gpu-temp" },
    naming_gpu_opts = {
        gpu_name = "GPU",
        gpu_temp = "GPU Temp",
        gpu_vram = "VRAM",
    },
}

memory = {
    enabled = true,
    header_color_memory = "red",
    header_name_memory = "--- RAM ---",
    header_enabled_memory = true,
    custom_separator_memory = {
        ram = ":",
        swap = ":",
    },
    ram = true,
    ram_used = true,
    ram_total = true,
    swap_used = true,
    swap_total = true,
    swap = false,
    order_memory = { "ram", "swap" },
    naming_memory_opts = {
        ram = "RAM",
        swap = "Swap",
    },
}

other = {
    enabled = true,
    header_color_other = "red",
    header_name_other = "--- WorkStation ---",
    header_enabled_other = true,
    custom_separator_other = {
        battery = ":",
        de = ":",
        fetch_info = ":",
        local_time = ":",
        shell = ":",
        terminal = ":",
        wm = ":",
    },
    de = true,
    fetch_info = true,
    wm = false,
    terminal = true,
    shell = true,
    battery = false,
    local_time = true,
    order_other = { "de", "fetch-info", "wm", "terminal", "shell", "battery", "locale-time" },
    naming_other_opts = {
        battery = "Battery",
        de = "DE",
        fetch_info = "Fetch",
        local_time = "Local Time",
        shell = "Shell",
        terminal = "Terminal",
        wm = "WM",
    },
}

disks = {
    enabled = true,
    header_color_disk = "red",
    header_name_disk = "--- Disk ---",
    custom_separator_disk = {
        disks = ":",
    },
    header_enabled_disk = true,
    list = true,
}
