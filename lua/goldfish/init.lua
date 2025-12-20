local M = {}

M.win = nil
M.buf = nil
M.timer = vim.uv.new_timer()
M.delay = 3000
M.commands = {}
M.state_path = vim.fn.stdpath("data") .. "/daily_tips_state.json"

local function is_window_open()
  return M.win and vim.api.nvim_win_is_valid(M.win)
end

local function destroy_window()
  if is_window_open() then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win = nil
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    vim.api.nvim_buf_delete(M.buf, { force = true })
  end
  M.buf = nil
end

local function get_daily_command(force_random)
  if #M.commands == 0 then return nil end

  local today = os.date("%Y%m%d")
  local state = {}

  local f_in = io.open(M.state_path, "r")
  if f_in then
    local content = f_in:read("*all")
    state = vim.fn.json_decode(content) or {}
    f_in:close()
  end

  local selected_index

  if force_random then
    math.randomseed(os.time())
    selected_index = math.random(1, #M.commands)

    local f_out = io.open(M.state_path, "w")
    if f_out then
      f_out:write(vim.fn.json_encode({ day = today, index = selected_index }))
      f_out:close()
    end
  elseif state.day == today and state.index then
    selected_index = state.index
  else
    math.randomseed(tonumber(today))
    selected_index = math.random(1, #M.commands)
  end

  return M.commands[selected_index]
end

local function open_floating_window(force_random)
  if is_window_open() then return end

  local tip = get_daily_command(force_random)
  if not tip then return end

  M.buf = vim.api.nvim_create_buf(false, true)

  local lines = {
    " 💡 Tip of the Day [" .. tip.category .. "] ",
    "",
    " Command: " .. tip.command,
    " Action:  " .. tip.description,
    "",
    " (Move to dismiss | :TipNext for new) "
  }

  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)

  local max_w = 0
  for _, l in ipairs(lines) do max_w = math.max(max_w, #l) end
  local width = max_w + 2
  local height = #lines

  local opts = {
    relative = "editor",
    anchor = "NE",
    row = 2,
    col = vim.o.columns - 2,
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    focusable = false,
  }

  M.win = vim.api.nvim_open_win(M.buf, false, opts)
  vim.api.nvim_set_option_value("winhl", "Normal:NormalFloat,FloatBorder:DiagnosticInfo", { win = M.win })
end

local function reset_timer()
  M.timer:stop()
  M.timer:start(M.delay, 0, vim.schedule_wrap(function()
    if vim.fn.mode() == "n" then
      open_floating_window(false)
    end
  end))
end

function M.show_next_tip()
  destroy_window()
  open_floating_window(true)
end

function M.setup(opts)
  local script_path = debug.getinfo(1).source:sub(2)
  local plugin_root = vim.fn.fnamemodify(script_path, ":h")
  local json_path = plugin_root .. "/cmd_flat.json"

  local f = io.open(json_path, "r")
  if f then
    local content = f:read("*all")
    f:close()
    M.commands = vim.fn.json_decode(content)
  else
    vim.notify("Could not find command file at " .. json_path, vim.log.levels.ERROR)
    return
  end

  vim.api.nvim_create_user_command("TipNext", function()
    M.show_next_tip()
  end, {})

  vim.keymap.set("n", "<leader>tn", ":TipNext<CR>", { silent = true, desc = "Next Daily Tip" })

  local group = vim.api.nvim_create_augroup("DailyTips", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "ModeChanged", "BufLeave" }, {
    group = group,
    callback = function()
      destroy_window()
      reset_timer()
    end,
  })

  reset_timer()
end

return M
