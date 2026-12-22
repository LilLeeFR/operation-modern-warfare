--!strict
-- Server-authoritative physics interaction tuning.
return table.freeze({
    GrabKey = Enum.KeyCode.G,
    ThrowKey = Enum.KeyCode.H,
    PushKey = Enum.KeyCode.Z,
    PullKey = Enum.KeyCode.X,
    MaximumGrabDistance = 18,
    HoldDistance = 5,
    HoldHeight = 1.2,
    MaximumObjectMass = 120,
    MaximumForce = 52000,
    MaximumVelocity = 75,
    Responsiveness = 32,
    ThrowSpeed = 72,
    PushImpulse = 38,
    PullImpulse = 28,
    RequestInterval = 0.075,
    AimDotMinimum = -0.35,
})
