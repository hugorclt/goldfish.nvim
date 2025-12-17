local M = {}

vim.opt.updatetime = 3000
M.win = nil
M.buf = nil

local function get_mode()
  local m = vim.fn.mode()

  if m == "n" then return "normal" end
  if m == "i" then return "insert" end
  if m == "v" or m == "V" or m == "\22" then return "visual" end

  return nil
end


local function is_window_open()
  return M.win and vim.api.nvim_win_is_valid(M.win)
end

local function is_buffer_valid()
  return M.buf and vim.api.nvim_buf_is_valid(M.buf)
end

local function destroy_window()
  if is_window_open() then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win = nil

  if is_buffer_valid() then
    vim.api.nvim_buf_delete(M.buf, { force = true })
  end
  M.buf = nil
end

local function open_floating_window()
  if is_window_open() then
    return
  end

  M.buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_option(M.buf, "bufhidden", "wipe")
  vim.api.nvim_buf_set_option(M.buf, "swapfile", false)

  local lines = {
    " Context Keys ",
    "",
    " gd  → Go to definition",
    " K   → Hover docs",
    " <leader>f → Format",
  }

  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)

  local width = 40
  local height = #lines
  local padding = 2

  local opts = {
    relative = "editor",
    anchor = "NE",
    row = padding,
    col = vim.o.columns - padding,
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    focusable = false,
  }

  M.win = vim.api.nvim_open_win(M.buf, false, opts)

  vim.api.nvim_win_set_option(M.win, "cursorline", false)
  vim.api.nvim_win_set_option(M.win, "number", false)
  vim.api.nvim_win_set_option(M.win, "relativenumber", false)
end

vim.api.nvim_create_autocmd("CursorHold", {
  callback = function()
    if vim.fn.mode() == "n" then
      open_floating_window()
    end
  end,
})

vim.api.nvim_create_autocmd({
  "CursorMoved",
  "InsertEnter",
  "ModeChanged",
  "BufLeave",
}, {
  callback = destroy_window,
})

vim.api.nvim_create_autocmd("VimResized", {
  callback = function()
    if is_window_open() then
      destroy_window()
      open_floating_window()
    end
  end,
})

function M.setup(opts)
  opts = opts or {}

  vim.keymap.set("n", "<Leader>h", open_floating_window, {
    desc = "Show context key hints",
  })
end

return M

