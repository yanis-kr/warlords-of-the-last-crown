extends RefCounted

const Guided = preload("res://scripts/core/guided_tutorial.gd")
const Game = Guided.Game

static func run(check: Callable) -> void:
    var campaign := Game.new(2, 912)
    var saved := campaign.snapshot()
    const PATH := "user://guided-isolation.save"
    var written := preload("res://scripts/core/campaign_save.gd").write(campaign, true, PATH)
    var bytes := FileAccess.get_file_as_bytes(PATH)
    var lesson := Guided.new()
    var opening := lesson.game.snapshot()
    var stale := lesson.begin()
    check.call(lesson.begin().is_empty() and lesson.execute({}).is_empty() and lesson.game.snapshot() == opening,
        "double Continue and invalid callbacks leave the reserved step untouched")
    lesson.restart()
    var first := lesson.begin()
    check.call(lesson.execute(stale).is_empty() and lesson.execute(first).get("ok", false)
        and lesson.execute(first).is_empty() and lesson.index == 1, "restart rejects stale animations and repeated activation")
    lesson.exit_lesson()
    check.call(lesson.finished and lesson.game == null and lesson.current().is_empty()
        and lesson.begin().is_empty(), "skipping disposes only the isolated lesson")
    lesson.restart()
    check.call(lesson.game.snapshot() == opening, "restart restores the complete seeded opening")
    var trace := _play(lesson, check)
    lesson.restart()
    check.call(not trace.is_empty() and _play(lesson, check) == trace,
        "all guided commands replay identically across the Steel checkpoint and Crown branch")
    check.call(written == OK and not bytes.is_empty() and FileAccess.get_file_as_bytes(PATH) == bytes
        and campaign.snapshot() == saved, "guided completion, restart and exit preserve campaign data and its save")
    DirAccess.remove_absolute(PATH)

static func _play(lesson: Guided, check: Callable) -> Array:
    var trace := []
    var ids := {}
    var chapters := {}
    var endings := []
    while not lesson.finished and trace.size() < Guided.Scenario.STEPS.size():
        var token := lesson.begin()
        if token.is_empty() or ids.has(token.id) or token.explanation.is_empty() or token.expected.is_empty() \
                or token.command.is_empty() or token.highlight.is_empty() or token.pointer.tile != token.camera \
                or not lesson.game.terrain.has(token.camera) or token.number != trace.size() + 1:
            check.call(false, "guided metadata missing or repeated at step %d" % lesson.index)
            return []
        ids[token.id] = true
        chapters[token.chapter] = true
        var before := lesson.game.snapshot()
        var result := lesson.execute(token)
        if not result.get("ok", false):
            check.call(false, "guided step %s expected %s" % [token.id, token.expected])
            return []
        if token.id in ["pan", "zoom", "preview", "forecast", "warning", "offer"]:
            check.call(lesson.game.snapshot() == before, "guided %s consumes no movement, resources or random state" % token.id)
        if token.id in ["steel", "crown"]:
            endings.append(lesson.game.campaign_outcome)
        trace.append([token.id, result, lesson.game.snapshot()])
    check.call(lesson.finished and lesson.current().is_empty() and chapters.keys() == range(1, 13)
        and endings == [Game.CampaignOutcome.STEEL, Game.CampaignOutcome.CROWN] and lesson.game.winner == 1,
        "every guided chapter uses executable steps and both legal victory paths")
    return trace
