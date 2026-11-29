import backend.Conductor;
import data.Section.SwagSection;
import data.Song.SwagSong;
import editors.charting.ChartingTiming;

/** BPM-aware chart section conversion tests. Run with tests/haxe/run-charting-timing.sh. */
class ChartingTimingSpec
{
  static function equal<T>(actual:T, expected:T, label:String):Void
  {
    if (actual != expected) throw '$label: expected $expected, got $actual';
  }

  static function near(actual:Float, expected:Float, label:String):Void
  {
    if (Math.abs(actual - expected) > 0.0001) throw '$label: expected $expected, got $actual';
  }

  static function main():Void
  {
    // Four chart sections with two tempo changes and a non-four-beat ending:
    // 120 BPM (2s), 240 BPM (1s + 1s), then 60 BPM (3s).
    var sections:Array<SwagSection> = [
      {sectionBeats: 4, changeBPM: false, bpm: 120},
      {sectionBeats: 4, changeBPM: true, bpm: 240},
      {sectionBeats: 4, changeBPM: false, bpm: 240},
      {sectionBeats: 3, changeBPM: true, bpm: 60}
    ];
    var song:SwagSong = {bpm: 120, notes: sections};
    Conductor.mapBPMChanges(song);
    var bpmChanges:Array<Dynamic> = cast Conductor.bpmChangeMap;

    equal(bpmChanges.length, 2, 'number of tempo-change map entries');
    equal(bpmChanges[0].stepTime, 16, 'first BPM change step');
    near(bpmChanges[0].songTime, 2000, 'first BPM change time');
    equal(bpmChanges[1].stepTime, 48, 'second BPM change step');
    near(bpmChanges[1].songTime, 4000, 'second BPM change time');

    for (boundary in [
      {section: 0, step: 0, time: 0.0},
      {section: 1, step: 16, time: 2000.0},
      {section: 2, step: 32, time: 3000.0},
      {section: 3, step: 48, time: 4000.0},
      {section: 4, step: 60, time: 7000.0}
    ])
    {
      equal(ChartingTiming.sectionStartStep(cast sections, boundary.section), boundary.step, 'section ${boundary.section} start step');
      near(ChartingTiming.sectionStartTime(cast sections, bpmChanges, 120, boundary.section), boundary.time, 'section ${boundary.section} start time');
    }

    near(ChartingTiming.sectionDuration(cast sections, bpmChanges, 120, 0), 2000, 'base-BPM section duration');
    near(ChartingTiming.sectionDuration(cast sections, bpmChanges, 120, 1), 1000, 'first changed-BPM section duration');
    near(ChartingTiming.sectionDuration(cast sections, bpmChanges, 120, 3), 3000, 'non-four-beat section duration');
    near(ChartingTiming.stepAtTime(bpmChanges, 120, 2500), 24, 'time to step after first BPM change');
    near(ChartingTiming.timeAtStep(bpmChanges, 120, 24), 2500, 'step to time after first BPM change');
    near(ChartingTiming.stepAtTime(bpmChanges, 120, 2010, 20), 15.84, 'note-offset step calculation at a BPM boundary');

    for (position in [
      {time: -1.0, section: 0},
      {time: 0.0, section: 0},
      {time: 1999.9, section: 0},
      {time: 2000.0, section: 1},
      {time: 2999.9, section: 1},
      {time: 3000.0, section: 2},
      {time: 3999.9, section: 2},
      {time: 4000.0, section: 3},
      {time: 6999.9, section: 3},
      {time: 7000.0, section: 3},
      {time: 9000.0, section: 3}
    ])
    {
      equal(ChartingTiming.sectionIndexAtTime(cast sections, bpmChanges, 120, position.time), position.section, 'time ${position.time} section');
    }

    for (position in [
      {step: 0.0, section: 0},
      {step: 15.99, section: 0},
      {step: 16.0, section: 1},
      {step: 31.99, section: 1},
      {step: 32.0, section: 2},
      {step: 48.0, section: 3},
      {step: 60.0, section: 3}
    ])
    {
      equal(ChartingTiming.sectionIndexAtStep(cast sections, position.step), position.section, 'step ${position.step} section');
    }

    // A BPM change on section zero overrides the chart-base tempo at step zero.
    var firstSectionBpm:Array<SwagSection> = [
      {sectionBeats: 4, changeBPM: true, bpm: 90},
      {sectionBeats: 3, changeBPM: false, bpm: 120}
    ];
    Conductor.mapBPMChanges({bpm: 120, notes: firstSectionBpm});
    var firstSectionChangesBpm:Array<Dynamic> = cast Conductor.bpmChangeMap;
    near(ChartingTiming.stepCrochetAtSection(cast firstSectionBpm, firstSectionChangesBpm, 120, 0), 166.6666666667, 'section-zero BPM override');

    // Missing/invalid section lengths keep the editor's four-beat fallback.
    equal(ChartingTiming.sectionStepCount({sectionBeats: null}), 16, 'missing section length');
    equal(ChartingTiming.sectionStepCount({sectionBeats: 0}), 16, 'zero section length');

    // Prefix-table helpers match direct linear section timing across empty, boundary, zero-step, and large multi-BPM charts.
    final emptyPrefix:Array<Int> = ChartingTiming.buildSectionStepPrefix([]);
    equal(ChartingTiming.sectionStartStepWithPrefix(emptyPrefix, 0), 0, 'empty prefix start step');
    equal(ChartingTiming.sectionIndexAtStepWithPrefix(emptyPrefix, 10), 0, 'empty prefix section index');
    near(ChartingTiming.sectionDurationWithPrefix(emptyPrefix, [], 120, 0), 0, 'empty prefix duration');

    final denseSections:Array<SwagSection> = [];
    for (i in 0...64)
    {
      denseSections.push({
        sectionBeats: (i % 5 == 0) ? 0.01 : ((i % 3 == 0) ? 3 : 4),
        changeBPM: (i % 4 == 0),
        bpm: 95 + (i * 3)
      });
    }
    Conductor.mapBPMChanges({bpm: 125, notes: denseSections});
    final denseBpm:Array<Dynamic> = cast Conductor.bpmChangeMap;
    final densePrefix:Array<Int> = ChartingTiming.buildSectionStepPrefix(cast denseSections);
    for (sec in -2...68)
    {
      equal(
        ChartingTiming.sectionStartStepWithPrefix(densePrefix, sec),
        ChartingTiming.sectionStartStep(cast denseSections, sec),
        'prefix start step parity at $sec'
      );
      near(
        ChartingTiming.sectionStartTimeWithPrefix(densePrefix, denseBpm, 125, sec),
        ChartingTiming.sectionStartTime(cast denseSections, denseBpm, 125, sec),
        'prefix start time parity at $sec'
      );
      near(
        ChartingTiming.sectionDurationWithPrefix(densePrefix, denseBpm, 125, sec),
        ChartingTiming.sectionDuration(cast denseSections, denseBpm, 125, sec),
        'prefix duration parity at $sec'
      );
      near(
        ChartingTiming.stepCrochetAtSectionWithPrefix(densePrefix, denseBpm, 125, sec),
        ChartingTiming.stepCrochetAtSection(cast denseSections, denseBpm, 125, sec),
        'prefix stepCrochet parity at $sec'
      );
    }
    for (probe in [-5.0, 0.0, 0.5, 15.999, 16.0, 16.001, 200.0, 9999.0, Math.NaN])
    {
      equal(
        ChartingTiming.sectionIndexAtStepWithPrefix(densePrefix, probe),
        ChartingTiming.sectionIndexAtStep(cast denseSections, probe),
        'prefix sectionIndexAtStep parity at $probe'
      );
    }

    // Duplicate-step / duplicate-time BPM entries pick the rightmost change, and null entries fall back safely.
    final duplicateChanges:Array<Dynamic> = [
      {stepTime: 0, songTime: 0, bpm: 100, stepCrochet: 150.0},
      {stepTime: 16, songTime: 2400, bpm: 150, stepCrochet: 100.0},
      {stepTime: 16, songTime: 2400, bpm: 200, stepCrochet: 75.0}
    ];
    near(ChartingTiming.timeAtStep(duplicateChanges, 100, 20), 2700.0, 'rightmost tie-break on duplicate stepTime');
    near(ChartingTiming.stepAtTime(duplicateChanges, 100, 2700.0), 20.0, 'rightmost tie-break on duplicate songTime');
    final sparseNullChanges:Array<Dynamic> = [null, {stepTime: 16, songTime: 2400, bpm: 200, stepCrochet: 75.0}];
    near(ChartingTiming.timeAtStep(sparseNullChanges, 100, 20), 2700.0, 'null entry fallback in timeAtStep');
    near(ChartingTiming.stepAtTime(sparseNullChanges, 100, 2700.0), 20.0, 'null entry fallback in stepAtTime');

    trace('ChartingTimingSpec passed');
  }
}
