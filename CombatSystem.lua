--// Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

--// Remote Event
local AttackEvent = ReplicatedStorage:WaitForChild("AttackEvent")

--// Combat Class (Metatable)
local Combat = {}
Combat.__index = Combat

--// Constructor
function Combat.new(player)
	local self = setmetatable({}, Combat)
	self.Player = player
	self.Character = player.Character or player.CharacterAdded:Wait()
	self.Humanoid = self.Character:WaitForChild("Humanoid")
	self.Root = self.Character:WaitForChild("HumanoidRootPart")

	self.Combo = 0
	self.LastAttackTime = 0
	self.Cooldown = 0.5

	return self
end

--// Combo Reset
function Combat:ResetCombo()
	self.Combo = 0
end

--// Increment Combo
function Combat:IncrementCombo()
	self.Combo += 1
	if self.Combo > 3 then
		self.Combo = 1
	end
end

--// Create Hitbox using CFrame
function Combat:CreateHitbox()
	local hitbox = Instance.new("Part")
	hitbox.Size = Vector3.new(4,4,4)
	hitbox.Transparency = 1
	hitbox.CanCollide = false
	hitbox.Anchored = true

	-- Position hitbox in front of player using CFrame
	hitbox.CFrame = self.Root.CFrame * CFrame.new(0,0,-3)

	hitbox.Parent = workspace

	return hitbox
end

--// Apply Damage
function Combat:ApplyDamage(targetHumanoid)
	if targetHumanoid and targetHumanoid ~= self.Humanoid then
		targetHumanoid:TakeDamage(10)
	end
end

--// Apply Knockback Physics
function Combat:ApplyKnockback(targetRoot)
	if not targetRoot then return end

	local force = Instance.new("BodyVelocity")
	force.MaxForce = Vector3.new(1e5,1e5,1e5)
	force.Velocity = self.Root.CFrame.LookVector * 50 + Vector3.new(0,20,0)
	force.Parent = targetRoot

	Debris:AddItem(force, 0.2)
end

--// Hit Detection
function Combat:HandleHit(hitbox)
	local touched = {}

	hitbox.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character and character:FindFirstChild("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and not touched[humanoid] then
			touched[humanoid] = true

			self:ApplyDamage(humanoid)
			self:ApplyKnockback(root)
		end
	end)

	Debris:AddItem(hitbox, 0.2)
end

--// Attack Logic
function Combat:Attack()
	-- Cooldown check
	if tick() - self.LastAttackTime < self.Cooldown then return end

	self.LastAttackTime = tick()

	-- Combo logic
	self:IncrementCombo()

	-- Create hitbox
	local hitbox = self:CreateHitbox()

	-- Detect hits
	self:HandleHit(hitbox)

	-- Reset combo if delay too long
	task.delay(2, function()
		if tick() - self.LastAttackTime >= 2 then
			self:ResetCombo()
		end
	end)
end

--// Player Combat Storage
local PlayerCombats = {}

--// Setup Player
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		PlayerCombats[player] = Combat.new(player)
	end)
end)

--// Cleanup
Players.PlayerRemoving:Connect(function(player)
	PlayerCombats[player] = nil
end)

--// Remote Handling (SECURE)
AttackEvent.OnServerEvent:Connect(function(player)
	local combat = PlayerCombats[player]
	if not combat then return end

	-- Basic security check
	if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
		return
	end

	combat:Attack()
end)
