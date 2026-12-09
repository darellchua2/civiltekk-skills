# Trigger-collision guard (tracker#4463): no two skills may claim one trigger
# phrase. Direction 1: the real corpus stays clean. Direction 2: a committed
# negative fixture (two synthetic skills sharing `unit test`) must fail —
# this is what catches a neutered guard.

@test "trigger-collision guard passes on the real corpus" {
    run node scripts/check-trigger-collisions.mjs skills
    [ "$status" -eq 0 ]
}

@test "trigger-collision guard fails on the negative fixture" {
    run node scripts/check-trigger-collisions.mjs tests/fixtures/trigger-collision
    [ "$status" -eq 1 ]
    [[ "$output" == *"TRIGGER COLLISION"* ]]
    [[ "$output" == *'"unit test"'* ]]
}
