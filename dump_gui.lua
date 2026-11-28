-- Dumps visible UI hierarchy (ClassName, Path, Text, Colors, Position/Size) to gui_dump.txt, clipboard, and F9
local Players = game:GetService("Players")
local P = Players.LocalPlayer

local out = {}
local matches = {}

local function add(line)
    out[#out + 1] = line
end

local function fmtColor(c)
    if typeof(c) ~= "Color3" then return "" end
    return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function dumpContainer(rootName, root)
    if not root then return end
    add("=== " .. rootName .. " ===")
    for _, gui in ipairs(root:GetChildren()) do
        if gui:IsA("ScreenGui") or gui:IsA("BillboardGui") or gui:IsA("SurfaceGui") then
            add(string.format("[%s] %s (Enabled=%s, DisplayOrder=%s)",
                gui.ClassName, gui:GetFullName(), tostring(gui.Enabled), tostring(gui:IsA("ScreenGui") and gui.DisplayOrder or "-")))
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("GuiObject") then
                    local txt = ""
                    pcall(function()
                        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                            txt = d.Text or ""
                        end
                    end)
                    local img = ""
                    pcall(function()
                        if d:IsA("ImageLabel") or d:IsA("ImageButton") then
                            img = " Img=" .. tostring(d.Image) .. " ImgCol=" .. fmtColor(d.ImageColor3)
                        end
                    end)
                    local line = string.format("  [%s] %s | Vis=%s | Pos=(%d,%d) Size=(%d,%d) | Bg=%s (Tr=%.2f)%s | Text=%q",
                        d.ClassName,
                        d:GetFullName(),
                        tostring(d.Visible),
                        math.floor(d.AbsolutePosition.X), math.floor(d.AbsolutePosition.Y),
                        math.floor(d.AbsoluteSize.X), math.floor(d.AbsoluteSize.Y),
                        fmtColor(d.BackgroundColor3), d.BackgroundTransparency,
                        img,
                        txt
                    )
                    add(line)
                    local lowName = d.Name:lower()
                    local lowTxt = txt:lower()
                    if lowName:find("skip", 1, true) or lowTxt:find("skip", 1, true) then
                        matches[#matches + 1] = line
                    end
                end
            end
        end
    end
end

dumpContainer("PlayerGui", P and P:FindFirstChildOfClass("PlayerGui"))
pcall(function() dumpContainer("CoreGui", game:GetService("CoreGui")) end)
if type(gethui) == "function" then
    local ok, hui = pcall(gethui)
    if ok and hui then pcall(function() dumpContainer("gethui", hui) end) end
end

local header = "--- SKIP MATCHES (" .. #matches .. ") ---\n" .. (#matches > 0 and table.concat(matches, "\n") or "(none)") .. "\n\n--- FULL GUI DUMP (" .. #out .. " lines) ---\n"
local fullText = header .. table.concat(out, "\n")

if type(writefile) == "function" then
    pcall(writefile, "gui_dump.txt", fullText)
    print("[GUI DUMP] Saved to gui_dump.txt (" .. #out .. " lines)")
end

local clip = setclipboard or toclipboard or (syn and syn.write_clipboard) or (Clipboard and Clipboard.set)
if type(clip) == "function" then
    pcall(clip, fullText)
    print("[GUI DUMP] Copied FULL dump (" .. #fullText .. " chars) to clipboard!")
end

print("--- SKIP MATCHES (" .. #matches .. ") ---")
for _, m in ipairs(matches) do
    print(m)
end
print("--- END GUI DUMP ---")
