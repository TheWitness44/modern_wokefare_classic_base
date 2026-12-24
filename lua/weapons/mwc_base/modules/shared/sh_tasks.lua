AddCSLuaFile()
require("mwc_utils")

SWEP.Tasks = {}
SWEP.m_bTickingTasks = false

local cvSprintReloads

local function rebuildTaskIndex(self)
    local map = {}
    for i = 1, #self.Tasks do
        local t = self.Tasks[i]
        if t and t.Name then
            map[t.Name] = i
        end
    end
    self.m_TaskIndexByName = map
    self.m_TaskIndexSource = self.Tasks
    return map
end

local function getTaskIndex(self, name)
    local map = self.m_TaskIndexByName
    if not map or self.m_TaskIndexSource ~= self.Tasks or self.Tasks[map[name] or 0] == nil
        or self.Tasks[map[name]].Name ~= name then
        map = rebuildTaskIndex(self)
    end
    return map[name] or 0
end

function SWEP:RegisterTask(task)
    for t, registeredTask in pairs(self.Tasks) do
        if registeredTask.Name == task.Name then
            self.Tasks[t] = table.Copy(task)
            self.m_TaskIndexByName = nil
            return
        end
    end

    self.Tasks[#self.Tasks + 1] = table.Copy(task)
    self.m_TaskIndexByName = nil
end

function SWEP:RemoveTask(name)
    for t = #self.Tasks, 1, -1 do
        if self.Tasks[t].Name == name then
            table.remove(self.Tasks, t)
            self.m_TaskIndexByName = nil
            break
        end
    end
end

function SWEP:TrySetTask(name)
    local requestedTaskIndex = getTaskIndex(self, name)

    if requestedTaskIndex == 0 then
        mwc_utils.ErrorPrint("TrySetTask: Trying to set a task that doesn't exist! (" .. name .. ")")
        return
    end

    local requestedTask = self.Tasks[requestedTaskIndex]
    local currentTask = self.Tasks[self:GetCurrentTask()]

    local reqPriority = requestedTask.Priority
    local curPriority = currentTask ~= nil and currentTask.Priority or 0

    cvSprintReloads = cvSprintReloads or GetConVar("mwc_sv_sprintreloads")
    if cvSprintReloads and cvSprintReloads:GetBool() then
        if currentTask ~= nil and currentTask.Flag == "Reloading" then
            curPriority = 7
        elseif requestedTask.Flag == "Reloading" then
            reqPriority = 7
        end
    end

    if not self.m_bTickingTasks and reqPriority <= curPriority then
        return
    end

    if not requestedTask:CanBeSet(self) then
        return
    end

    if currentTask ~= nil then
        if currentTask.Flag ~= nil then
            self:RemoveFlag(currentTask.Flag)
        end

        if currentTask.OnInterrupted ~= nil then
            currentTask:OnInterrupted(self, requestedTask.Name)
        end
    end

    self:SetCurrentTask(requestedTaskIndex)
    currentTask = self.Tasks[self:GetCurrentTask()]

    if currentTask.Flag ~= nil then
        self:AddFlag(currentTask.Flag)
    end

    if currentTask.OnSet ~= nil then
        currentTask:OnSet(self)
    end

    mwc_utils.DevPrint("TrySetTask: Set " .. currentTask.Name)
end

function SWEP:TickTasks()
    local curIdx = self:GetCurrentTask()
    if curIdx == 0 then return end
    local currentTask = self.Tasks[curIdx]

    self.m_bTickingTasks = true

    if currentTask ~= nil and currentTask:Think(self) then
        mwc_utils.DevPrint("TickTasks: Done with " .. currentTask.Name)

        if currentTask.Flag ~= nil then
            self:RemoveFlag(currentTask.Flag)
        end

        if self.Tasks[self:GetCurrentTask()] == currentTask then
            self:SetCurrentTask(0) --no task
        end
    end

    self.m_bTickingTasks = false
end

function SWEP:GetTaskByName(name)
    local idx = getTaskIndex(self, name)
    return idx > 0 and self.Tasks[idx] or nil
end