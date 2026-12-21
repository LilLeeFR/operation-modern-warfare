local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local CameraController = require(script.Parent.Controllers.CameraController)
local PlayerController = require(script.Parent.Controllers.PlayerController)
local InputController = require(script.Parent.Controllers.InputController)
local CharacterController = require(script.Parent.Controllers.CharacterController)
local AnimationController = require(script.Parent.Controllers.AnimationController)
local WeaponController = require(script.Parent.Controllers.WeaponController)

CameraController.Initialize()
PlayerController.Initialize()
CharacterController.Initialize()
AnimationController.Initialize()
WeaponController.Initialize()
InputController.Initialize()

Logger.Info("Client foundation and weapon controls initialized.")
