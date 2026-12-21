local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local InputController = require(script.Parent.Controllers.InputController)
local CameraController = require(script.Parent.Controllers.CameraController)
local CharacterController = require(script.Parent.Controllers.CharacterController)
local AnimationController = require(script.Parent.Controllers.AnimationController)
local PlayerController = require(script.Parent.Controllers.PlayerController)
local SandboxController = require(script.Parent.Controllers.SandboxController)

CameraController.Initialize()
CharacterController.Initialize()
AnimationController.Initialize()
PlayerController.Initialize()
InputController.Initialize()
SandboxController.Initialize()

Logger.Info("SWORDMASTERS client foundation initialized.")
