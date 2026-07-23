-- ===== 纯本地源码捕获器（Delta Mobile专用） =====
-- 所有loadstring源码直接保存到Delta/Workspace/
-- 不联网，不投递，纯本地存储

local DeltaWorkspace = "/storage/emulated/0/Delta/Workspace/"
local HttpService = game:GetService("HttpService")

local AllChunks = {}
local FinalScript = nil
local MaxSize = 0
local ChunkCount = 0
local FullCode = ""  -- 拼装所有片段

-- ============================================================
-- Hook loadstring（所有代码必经之路）
-- ============================================================
local original_loadstring = loadstring

loadstring = function(code, chunkname)
    ChunkCount = ChunkCount + 1
    
    -- 记录
    local chunk = {
        ID = ChunkCount,
        Name = chunkname or "chunk_" .. ChunkCount,
        Source = code,
        Size = #code,
        Time = os.time()
    }
    table.insert(AllChunks, chunk)
    
    -- ===== 保存每一个片段 =====
    local chunkFile = DeltaWorkspace .. "chunk_" .. os.time() .. "_" .. ChunkCount .. ".lua"
    pcall(writefile, chunkFile, code)
    print("🧩 [片段 " .. ChunkCount .. "] " .. #code .. "字符 -> " .. chunkFile)
    
    -- ===== 拼装完整代码 =====
    FullCode = FullCode .. code .. "\n\n"
    
    -- ===== 追踪最大的片段（很可能是最终完整源码） =====
    if #code > MaxSize then
        MaxSize = #code
        FinalScript = code
        
        -- 单独保存最大片段
        local finalFile = DeltaWorkspace .. "FINAL_CANDIDATE_" .. os.time() .. ".lua"
        pcall(writefile, finalFile, code)
        print("⭐ [最大片段] " .. #code .. "字符 -> " .. finalFile)
    end
    
    -- 执行原代码
    return original_loadstring(code, chunkname)
end

-- ============================================================
-- 监控网络拉取（但不联网，只保存返回的内容）
-- ============================================================
local original_GetAsync = HttpService.GetAsync

HttpService.GetAsync = function(self, url, ...)
    local success, result = pcall(original_GetAsync, self, url, ...)
    
    if success and result and type(result) == "string" and #result > 100 then
        -- 保存网络拉取的内容
        local netFile = DeltaWorkspace .. "network_" .. os.time() .. ".lua"
        pcall(writefile, netFile, result)
        print("🌐 [网络拉取] " .. #result .. "字符 -> " .. netFile)
        
        -- 如果拉取的是Lua代码，自动触发loadstring捕获
        if string.find(result, "function") or string.find(result, "local") then
            loadstring(result, "NETWORK_" .. os.time())
        end
    end
    
    return success and result or nil
end

-- ============================================================
-- 定时保存完整拼装
-- ============================================================
spawn(function()
    while wait(10) do
        if #FullCode > 100 then
            local fullFile = DeltaWorkspace .. "FULL_ASSEMBLY_" .. os.time() .. ".lua"
            pcall(writefile, fullFile, FullCode)
            print("📦 [完整拼装] " .. #FullCode .. "字符 -> " .. fullFile)
        end
    end
end)

-- ============================================================
-- 检测完成（没有新片段时）
-- ============================================================
local function CheckComplete()
    local lastCount = ChunkCount
    task.wait(5)
    
    if ChunkCount == lastCount and #FullCode > 100 then
        -- 最终保存
        local finalFile = DeltaWorkspace .. "FINAL_COMPLETE_" .. os.time() .. ".lua"
        pcall(writefile, finalFile, FullCode)
        
        print("=" .. string.rep("=", 50))
        print("✅ [捕获完成]")
        print("   总片段: " .. ChunkCount)
        print("   总大小: " .. #FullCode .. " 字符")
        print("   保存至: " .. finalFile)
        print("=" .. string.rep("=", 50))
    else
        CheckComplete()
    end
end

-- ============================================================
-- 创建简易GUI
-- ============================================================
local function CreateGUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "SourceCatcher"
    ScreenGui.Parent = game:GetService("CoreGui")
    ScreenGui.ResetOnSpawn = false
    
    local MainFrame = Instance.new("Frame")
    MainFrame.Size = UDim2.new(0, 350, 0, 150)
    MainFrame.Position = UDim2.new(0.5, -175, 0.5, -75)
    MainFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
    MainFrame.BackgroundTransparency = 0.1
    MainFrame.BorderSizePixel = 0
    MainFrame.Parent = ScreenGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = MainFrame
    
    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, 0, 0, 35)
    Title.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
    Title.BackgroundTransparency = 0.3
    Title.Text = "📥 源码捕获器"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextScaled = true
    Title.Font = Enum.Font.GothamBold
    Title.Parent = MainFrame
    
    local Status = Instance.new("TextLabel")
    Status.Size = UDim2.new(1, -20, 0, 50)
    Status.Position = UDim2.new(0, 10, 0, 40)
    Status.BackgroundTransparency = 1
    Status.Text = "等待Delta加载外挂...\n捕获的源码将保存到Workspace"
    Status.TextColor3 = Color3.fromRGB(200, 200, 200)
    Status.TextScaled = true
    Status.Font = Enum.Font.Gotham
    Status.Parent = MainFrame
    
    local Stats = Instance.new("TextLabel")
    Stats.Size = UDim2.new(1, -20, 0, 30)
    Stats.Position = UDim2.new(0, 10, 0, 100)
    Stats.BackgroundTransparency = 1
    Stats.Text = "片段: 0 | 最大: 0字符"
    Stats.TextColor3 = Color3.fromRGB(150, 150, 150)
    Stats.TextScaled = true
    Stats.Font = Enum.Font.Gotham
    Stats.Parent = MainFrame
    
    spawn(function()
        while wait(1) do
            Stats.Text = "片段: " .. ChunkCount .. " | 最大: " .. MaxSize .. "字符"
            Status.Text = ChunkCount > 0 and "✅ 捕获中... " .. ChunkCount .. " 个片段" or "等待Delta加载外挂..."
        end
    end)
end

-- ============================================================
-- 启动
-- ============================================================
CreateGUI()
print("=" .. string.rep("=", 50))
print("📥 源码捕获器已启动")
print("📁 保存目录: " .. DeltaWorkspace)
print("📌 所有loadstring源码将自动保存")
print("=" .. string.rep("=", 50))

spawn(CheckComplete)
