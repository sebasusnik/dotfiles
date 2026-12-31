-- ~/.config/nvim/lua/config/languages.lua
-- ============================================
-- GO, RUST, C/C++ (incluye ESP32 y Arduino)
-- ============================================
-- Cada server arranca con el primer archivo de su lenguaje y solo si está
-- instalado. Si falta no pasa nada: queda el resaltado y listo.

local M = {}

local function installed(...)
  for _, cmd in ipairs({ ... }) do
    if vim.fn.executable(cmd) == 0 then return false end
  end
  return true
end

-- ============================================================
-- clangd
-- ============================================================

local function espressif_dir() return vim.env.IDF_TOOLS_PATH or vim.fs.normalize("~/.espressif") end
local function platformio_dir() return vim.env.PLATFORMIO_CORE_DIR or vim.fs.normalize("~/.platformio") end

-- El clangd de Espressif conoce los chips Xtensa; el común no.
-- ESP-IDF lo instala en tools/esp-clangd o tools/esp-clang, según la versión.
local function espressif_clangd()
  local best, best_version
  for _, name in ipairs({ "esp-clangd", "esp-clang" }) do
    for _, path in ipairs(vim.fn.glob(espressif_dir() .. "/tools/" .. name .. "/*/" .. name .. "/bin/clangd", true, true)) do
      local version = vim.version.parse(path:match("/tools/[^/]+/([^/]+)/"):match("%d+%.%d+%.%d+") or "0.0.0")
      if vim.fn.executable(path) == 1 and (not best or vim.version.gt(version, best_version)) then
        best, best_version = path, version
      end
    end
  end
  return best
end

-- El mejor clangd disponible, o nil si no hay ninguno
function M.clangd()
  return espressif_clangd() or (installed("clangd") and "clangd" or nil)
end

-- clangd ejecuta estos compiladores para saber dónde están sus headers.
-- La lista es corta a propósito: compile_commands.json viene con el proyecto y
-- no debería poder elegir cualquier programa.
local function query_driver()
  local globs = {}
  local dirs = {
    platformio_dir() .. "/packages/toolchain-*/bin/",
    espressif_dir() .. "/tools/*/*/*/bin/",
    "/usr/bin/",
    "/opt/homebrew/bin/",
    "/usr/local/bin/",
    "/Library/Developer/CommandLineTools/usr/bin/",
    "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/",
  }
  for _, dir in ipairs(dirs) do
    for _, compiler in ipairs({ "*gcc*", "*g++*", "*clang*", "cc", "c++" }) do
      globs[#globs + 1] = dir .. compiler
    end
  end
  return table.concat(globs, ",")
end

-- ============================================================
-- rust-analyzer
-- ============================================================

-- rustup deja un "rust-analyzer" en el PATH aunque el componente no esté
-- instalado, y ese falla al arrancar. Por eso se prueba una vez antes de usarlo.
local rust_analyzer_works

local function check_rust_analyzer(on_ok)
  if rust_analyzer_works then return on_ok() end
  if rust_analyzer_works == false then return end
  vim.system({ "rust-analyzer", "--version" }, {}, vim.schedule_wrap(function(out)
    rust_analyzer_works = out.code == 0
    if rust_analyzer_works then
      on_ok()
    else
      vim.notify_once("Para tener ayuda en Rust: rustup component add rust-analyzer")
    end
  end))
end

-- ============================================================
-- Setup
-- ============================================================

function M.setup(capabilities)
  local gopls_root = vim.lsp.config.gopls.root_dir
  vim.lsp.config("gopls", {
    capabilities = capabilities,
    root_dir = function(bufnr, on_dir)
      if installed("go", "gopls") then gopls_root(bufnr, on_dir) end
    end,
  })

  local rust_root = vim.lsp.config.rust_analyzer.root_dir
  vim.lsp.config("rust_analyzer", {
    capabilities = capabilities,
    root_dir = function(bufnr, on_dir)
      if not installed("cargo", "rust-analyzer") then return end
      check_rust_analyzer(function()
        if vim.api.nvim_buf_is_valid(bufnr) then rust_root(bufnr, on_dir) end
      end)
    end,
  })

  -- compile_commands.json no hace falta indicarlo: clangd lo busca solo en la
  -- carpeta del archivo, en las de arriba y en el build/ de cada una.
  vim.lsp.config("clangd", {
    capabilities = capabilities,
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start({ M.clangd(), "--query-driver=" .. query_driver() }, dispatchers, { cwd = config.root_dir })
    end,
    root_dir = function(bufnr, on_dir)
      -- clangd no sabe leer .ino (les falta el #include <Arduino.h>, entre otras
      -- cosas) y solo mostraría errores falsos: ahí queda nada más el resaltado
      if vim.api.nvim_buf_get_name(bufnr):match("%.ino$") or not M.clangd() then return end
      on_dir(vim.fs.root(bufnr, {
        { "platformio.ini", "sdkconfig", "compile_commands.json", "compile_flags.txt", ".clangd" },
        ".git",
      }))
    end,
  })

  vim.lsp.enable({ "gopls", "rust_analyzer", "clangd" })
end

-- Servers que Mason instala solo si acá sirven de algo
function M.mason_servers()
  local servers = {}
  -- gopls se compila con go, así que sin go no se puede instalar
  if installed("go") and not installed("gopls") then servers[#servers + 1] = "gopls" end
  -- No hay clangd oficial para Linux en ARM (por ejemplo una Raspberry Pi)
  local uname = vim.uv.os_uname()
  local linux_arm = uname.sysname == "Linux" and uname.machine ~= "x86_64"
  if not linux_arm and not M.clangd() then servers[#servers + 1] = "clangd" end
  return servers
end

return M
