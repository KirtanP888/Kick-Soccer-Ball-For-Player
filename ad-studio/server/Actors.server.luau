-- Builds one R15 avatar per outfit in kit/Outfits.luau and puts them in
-- ReplicatedStorage.AdActors. Only the server can turn a HumanoidDescription into a
-- character, so the client (client/Director.client.luau) waits for these and clones them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outfits = require(ReplicatedStorage.AdKit.Outfits)

local folder = Instance.new("Folder")
folder.Name = "AdActors"

local function describe(o, withAssets: boolean)
	local d = Instance.new("HumanoidDescription")
	if withAssets then
		local ids = {}
		for _, id in o.hair or {} do
			table.insert(ids, tostring(id))
		end
		d.HairAccessory = table.concat(ids, ",")
		d.Face = o.face or 0
	end
	d.HeightScale = o.height or 1
	d.WidthScale = o.width or 1
	d.HeadScale = o.head or 1
	d.DepthScale = o.width or 1
	d.BodyTypeScale = 0
	d.ProportionScale = 0
	local skin = o.skin or Outfits.Skin.tan
	d.HeadColor = skin
	d.TorsoColor = o.shirt or skin
	d.LeftArmColor = skin
	d.RightArmColor = skin
	d.LeftLegColor = o.pants or skin
	d.RightLegColor = o.pants or skin
	return d
end

for name, o in Outfits.Avatars do
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(describe(o, true), Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("[AdActors] " .. name .. ": accessories failed to load, building without them:", model)
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescription(describe(o, false), Enum.HumanoidRigType.R15)
		end)
	end
	if not ok then
		warn("[AdActors] could not build " .. name, model)
		continue
	end
	Outfits.Paint(model, o)
	local head = model:FindFirstChild("Head")
	if o.classic and head then
		-- Classic look: plain head with the built-in smile decal, no dynamic face.
		for _, d in model:GetDescendants() do
			if d:IsA("FaceControls") or (d:IsA("Decal") and d.Parent == head) then
				d:Destroy()
			end
		end
		if head:IsA("MeshPart") then
			head.TextureID = ""
		end
		local face = Instance.new("Decal")
		face.Name = "ClassicFace"
		face.Face = Enum.NormalId.Front
		face.Texture = "rbxasset://textures/face.png"
		face.Parent = head
	end
	model.Name = name
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	model.Parent = folder
end

-- Image ids of the rig faces (a catalog face is a Decal inside the asset)
local InsertService = game:GetService("InsertService")
for key, id in Outfits.RigFaces do
	local ok, asset = pcall(function()
		return InsertService:LoadAsset(id)
	end)
	local decal = ok and asset:FindFirstChildWhichIsA("Decal", true)
	if decal then
		folder:SetAttribute("Face_" .. key, decal.Texture)
	else
		warn("[AdActors] could not load face", key, id)
	end
end

folder.Parent = ReplicatedStorage
folder:SetAttribute("Ready", true)
