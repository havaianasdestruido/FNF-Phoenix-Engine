package editors.charting;

/**
 * Chart section conversions that work with Psych-style BPM maps.
 *
 * Sections are measured in steps (four steps per beat), while the conductor
 * map converts those steps to milliseconds. Keeping the two conversions here
 * makes chart navigation and the editor grid use the same boundaries as
 * playback.
 */
class ChartingTiming
{
  /** Returns the number of steps in a section, using the chart's 4-beat default. */
  public static function sectionStepCount(section:Dynamic):Int
  {
    if (section == null) return 16;

    var beats:Float = positiveNumber(Reflect.field(section, 'sectionBeats'), 4);
    return Math.round(beats * 4);
  }

  /** Returns the cumulative step at the beginning of a section. */
  public static function sectionStartStep(sections:Array<Dynamic>, sectionIndex:Int):Int
  {
    if (sections == null || sections.length == 0 || sectionIndex <= 0) return 0;

    var endIndex:Int = sectionIndex > sections.length ? sections.length : sectionIndex;
    var totalSteps:Int = 0;
    for (i in 0...endIndex)
      totalSteps += sectionStepCount(sections[i]);

    return totalSteps;
  }

  /** Finds the section containing a step. Times beyond the chart use its last section. */
  public static function sectionIndexAtStep(sections:Array<Dynamic>, step:Float):Int
  {
    if (sections == null || sections.length == 0 || Math.isNaN(step) || step <= 0) return 0;

    var sectionStart:Int = 0;
    for (i in 0...sections.length)
    {
      var sectionEnd:Int = sectionStart + sectionStepCount(sections[i]);
      if (step < sectionEnd || i == sections.length - 1) return i;
      sectionStart = sectionEnd;
    }

    return sections.length - 1;
  }

  /**
   * Builds a cumulative step prefix table of length `sections.length + 1`
   * (`prefix[0] = 0`, `prefix[i + 1] = prefix[i] + sectionStepCount(sections[i])`).
   *
   * @param sections Chart sections list.
   * @return Prefix step table enabling `O(1)` section-start and `O(log S)` section-index lookups.
   */
  public static function buildSectionStepPrefix(sections:Array<Dynamic>):Array<Int>
  {
    if (sections == null || sections.length == 0) return [0];

    final len:Int = sections.length;
    final prefix:Array<Int> = [];
    prefix.resize(len + 1);
    var totalSteps:Int = 0;
    prefix[0] = 0;
    for (i in 0...len)
    {
      totalSteps += sectionStepCount(sections[i]);
      prefix[i + 1] = totalSteps;
    }
    return prefix;
  }

  /**
   * Returns the cumulative step at the beginning of `sectionIndex` in `O(1)` using `prefix`.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param sectionIndex Target section index.
   * @return Cumulative step count at `sectionIndex`.
   */
  public static function sectionStartStepWithPrefix(prefix:Array<Int>, sectionIndex:Int):Int
  {
    if (prefix == null || prefix.length <= 1 || sectionIndex <= 0) return 0;

    final sectionCount:Int = prefix.length - 1;
    final endIndex:Int = sectionIndex > sectionCount ? sectionCount : sectionIndex;
    return prefix[endIndex];
  }

  /**
   * Finds the section containing `step` in `O(log S)` using `prefix`.
   * Times beyond the chart use its last section.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param step Target step position.
   * @return Section index containing `step`.
   */
  public static function sectionIndexAtStepWithPrefix(prefix:Array<Int>, step:Float):Int
  {
    if (prefix == null || prefix.length <= 1 || Math.isNaN(step) || step <= 0) return 0;

    final sectionCount:Int = prefix.length - 1;
    if (step >= prefix[sectionCount - 1]) return sectionCount - 1;

    var lo:Int = 0;
    var hi:Int = sectionCount - 1;
    while (lo < hi)
    {
      final mid:Int = (lo + hi) >> 1;
      if (step < prefix[mid + 1])
        hi = mid;
      else
        lo = mid + 1;
    }
    return lo;
  }

  /**
   * Converts a step position to milliseconds in `O(log B)` using the active BPM-map entry.
   *
   * @param bpmChanges Beat/step-sorted Conductor BPM change map.
   * @param baseBpm Base song BPM when no prior BPM change applies.
   * @param step Target step position.
   * @return Absolute song position in milliseconds.
   */
  public static function timeAtStep(bpmChanges:Array<Dynamic>, baseBpm:Float, step:Float):Float
  {
    var baseStepCrochet:Float = 15000 / positiveNumber(baseBpm, 100);
    var lastStepTime:Float = 0;
    var lastSongTime:Float = 0;
    var lastStepCrochet:Float = baseStepCrochet;

    final change:Dynamic = findBpmChangeAtStep(bpmChanges, step);
    if (change != null)
    {
      lastStepTime = number(Reflect.field(change, 'stepTime'), 0);
      lastSongTime = number(Reflect.field(change, 'songTime'), 0);
      lastStepCrochet = stepCrochet(change, baseStepCrochet);
    }

    return lastSongTime + (step - lastStepTime) * lastStepCrochet;
  }

  /**
   * Converts milliseconds to steps in `O(log B)` using the active BPM-map entry.
   *
   * @param bpmChanges Time-sorted Conductor BPM change map.
   * @param baseBpm Base song BPM when no prior BPM change applies.
   * @param time Playback time in milliseconds.
   * @param offset Optional note offset in milliseconds.
   * @return Song position in steps.
   */
  public static function stepAtTime(bpmChanges:Array<Dynamic>, baseBpm:Float, time:Float, offset:Float = 0):Float
  {
    var baseStepCrochet:Float = 15000 / positiveNumber(baseBpm, 100);
    var lastStepTime:Float = 0;
    var lastSongTime:Float = 0;
    var lastStepCrochet:Float = baseStepCrochet;

    final change:Dynamic = findBpmChangeAtTime(bpmChanges, time);
    if (change != null)
    {
      lastStepTime = number(Reflect.field(change, 'stepTime'), 0);
      lastSongTime = number(Reflect.field(change, 'songTime'), 0);
      lastStepCrochet = stepCrochet(change, baseStepCrochet);
    }

    return lastStepTime + (time - offset - lastSongTime) / lastStepCrochet;
  }

  /** Returns the start time of a section (or the chart end when sectionIndex == length). */
  public static function sectionStartTime(sections:Array<Dynamic>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    return timeAtStep(bpmChanges, baseBpm, sectionStartStep(sections, sectionIndex));
  }

  /**
   * Returns the start time of `sectionIndex` in `O(log B)` using a prebuilt step `prefix`.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param bpmChanges Conductor BPM change map.
   * @param baseBpm Base song BPM.
   * @param sectionIndex Target section index.
   * @return Section start time in milliseconds.
   */
  public static function sectionStartTimeWithPrefix(prefix:Array<Int>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    return timeAtStep(bpmChanges, baseBpm, sectionStartStepWithPrefix(prefix, sectionIndex));
  }

  /** Returns the section containing a playback time, clamped to the available chart. */
  public static function sectionIndexAtTime(sections:Array<Dynamic>, bpmChanges:Array<Dynamic>, baseBpm:Float, time:Float):Int
  {
    return sectionIndexAtStep(sections, stepAtTime(bpmChanges, baseBpm, time));
  }

  /**
   * Returns the section containing `time` in `O(log B + log S)` using a prebuilt step `prefix`.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param bpmChanges Conductor BPM change map.
   * @param baseBpm Base song BPM.
   * @param time Playback time in milliseconds.
   * @return Section index containing `time`.
   */
  public static function sectionIndexAtTimeWithPrefix(prefix:Array<Int>, bpmChanges:Array<Dynamic>, baseBpm:Float, time:Float):Int
  {
    return sectionIndexAtStepWithPrefix(prefix, stepAtTime(bpmChanges, baseBpm, time));
  }

  /** Returns the duration of a section in milliseconds, including its own BPM change. */
  public static function sectionDuration(sections:Array<Dynamic>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    if (sections == null || sectionIndex < 0 || sectionIndex >= sections.length) return 0;

    return sectionStartTime(sections, bpmChanges, baseBpm, sectionIndex + 1)
      - sectionStartTime(sections, bpmChanges, baseBpm, sectionIndex);
  }

  /**
   * Returns the duration of `sectionIndex` in milliseconds in `O(log B)` using `prefix`.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param bpmChanges Conductor BPM change map.
   * @param baseBpm Base song BPM.
   * @param sectionIndex Target section index.
   * @return Section duration in milliseconds (`0` when out of bounds).
   */
  public static function sectionDurationWithPrefix(prefix:Array<Int>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    if (prefix == null || prefix.length <= 1 || sectionIndex < 0 || sectionIndex >= prefix.length - 1) return 0;

    return timeAtStep(bpmChanges, baseBpm, prefix[sectionIndex + 1])
      - timeAtStep(bpmChanges, baseBpm, prefix[sectionIndex]);
  }

  /** Returns the step duration active at the beginning of a section. */
  public static function stepCrochetAtSection(sections:Array<Dynamic>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    var step:Float = sectionStartStep(sections, sectionIndex);
    var baseStepCrochet:Float = 15000 / positiveNumber(baseBpm, 100);
    final change:Dynamic = findBpmChangeAtStep(bpmChanges, step);
    return change != null ? stepCrochet(change, baseStepCrochet) : baseStepCrochet;
  }

  /**
   * Returns the step duration active at the beginning of `sectionIndex` in `O(log B)` using `prefix`.
   *
   * @param prefix Prefix step table built by `buildSectionStepPrefix`.
   * @param bpmChanges Conductor BPM change map.
   * @param baseBpm Base song BPM.
   * @param sectionIndex Target section index.
   * @return Active `stepCrochet` in milliseconds.
   */
  public static function stepCrochetAtSectionWithPrefix(prefix:Array<Int>, bpmChanges:Array<Dynamic>, baseBpm:Float, sectionIndex:Int):Float
  {
    final step:Float = sectionStartStepWithPrefix(prefix, sectionIndex);
    final baseStepCrochet:Float = 15000 / positiveNumber(baseBpm, 100);
    final change:Dynamic = findBpmChangeAtStep(bpmChanges, step);
    return change != null ? stepCrochet(change, baseStepCrochet) : baseStepCrochet;
  }

  static function findBpmChangeAtStep(bpmChanges:Array<Dynamic>, step:Float):Dynamic
  {
    if (bpmChanges == null || bpmChanges.length == 0 || Math.isNaN(step)) return null;

    var lo:Int = 0;
    var hi:Int = bpmChanges.length - 1;
    var best:Int = -1;
    while (lo <= hi)
    {
      final mid:Int = (lo + hi) >> 1;
      final candidate:Dynamic = bpmChanges[mid];
      if (candidate == null) return findBpmChangeAtStepLinear(bpmChanges, step);
      if (number(Reflect.field(candidate, 'stepTime'), 0) <= step)
      {
        best = mid;
        lo = mid + 1;
      }
      else
      {
        hi = mid - 1;
      }
    }
    return best >= 0 ? bpmChanges[best] : null;
  }

  static function findBpmChangeAtStepLinear(bpmChanges:Array<Dynamic>, step:Float):Dynamic
  {
    var matched:Dynamic = null;
    for (change in bpmChanges)
    {
      if (change != null && number(Reflect.field(change, 'stepTime'), 0) <= step)
        matched = change;
    }
    return matched;
  }

  static function findBpmChangeAtTime(bpmChanges:Array<Dynamic>, time:Float):Dynamic
  {
    if (bpmChanges == null || bpmChanges.length == 0 || Math.isNaN(time)) return null;

    var lo:Int = 0;
    var hi:Int = bpmChanges.length - 1;
    var best:Int = -1;
    while (lo <= hi)
    {
      final mid:Int = (lo + hi) >> 1;
      final candidate:Dynamic = bpmChanges[mid];
      if (candidate == null) return findBpmChangeAtTimeLinear(bpmChanges, time);
      if (number(Reflect.field(candidate, 'songTime'), 0) <= time)
      {
        best = mid;
        lo = mid + 1;
      }
      else
      {
        hi = mid - 1;
      }
    }
    return best >= 0 ? bpmChanges[best] : null;
  }

  static function findBpmChangeAtTimeLinear(bpmChanges:Array<Dynamic>, time:Float):Dynamic
  {
    var matched:Dynamic = null;
    for (change in bpmChanges)
    {
      if (change != null && number(Reflect.field(change, 'songTime'), 0) <= time)
        matched = change;
    }
    return matched;
  }

  static function stepCrochet(change:Dynamic, fallback:Float):Float
  {
    var mappedStepCrochet:Float = positiveNumber(Reflect.field(change, 'stepCrochet'), 0);
    if (mappedStepCrochet > 0) return mappedStepCrochet;

    var bpm:Float = positiveNumber(Reflect.field(change, 'bpm'), 15000 / fallback);
    return 15000 / bpm;
  }

  static function positiveNumber(value:Dynamic, fallback:Float):Float
  {
    var parsed:Float = number(value, fallback);
    return parsed > 0 ? parsed : fallback;
  }

  static function number(value:Dynamic, fallback:Float):Float
  {
    if (value == null) return fallback;
    if (Std.isOfType(value, Float))
    {
      final numeric:Float = cast value;
      return (Math.isNaN(numeric) || !Math.isFinite(numeric)) ? fallback : numeric;
    }

    var parsed:Float = Std.parseFloat(Std.string(value));
    return Math.isNaN(parsed) ? fallback : parsed;
  }
}
