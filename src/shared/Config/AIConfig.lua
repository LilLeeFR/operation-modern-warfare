local AIConfig = {
    Enabled = true,
    FriendlyCount = 49,
    EnemyCount = 50,
    ThinkInterval = 0.8,
    DetectionRange = 190,
    AttackRange = 105,
    AttackDamage = 7,
    AttackInterval = 0.85,
    Health = 100,
    WalkSpeed = 13,
    FollowDistance = 24,
    RepathDistance = 12,
    SpawnRadiusMin = 24,
    SpawnRadiusMax = 82,
}
return table.freeze(AIConfig)
