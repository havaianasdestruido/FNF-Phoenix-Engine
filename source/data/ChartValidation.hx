package data;

/** Validates the fields chart conversion and gameplay index directly. */
class ChartValidation
{
  /**
   * Return a diagnostic for malformed chart data, or null when it is usable.
   * @param chart Parsed song object.
   * @return Error description, or null for a valid chart.
   */
  public static function error(chart:Dynamic):Null<String>
  {
    if (chart == null || !Reflect.isObject(chart)) return 'chart root must be an object';
    final bpm:Dynamic = Reflect.field(chart, 'bpm');
    if (!isPositiveNumber(bpm)) return 'bpm must be a finite positive number';
    final sections:Dynamic = Reflect.field(chart, 'notes');
    if (!Std.isOfType(sections, Array)) return 'notes must be an array';
    for (sectionIndex in 0...(cast sections:Array<Dynamic>).length)
    {
      final section = (cast sections:Array<Dynamic>)[sectionIndex];
      if (section == null || !Reflect.isObject(section)) return 'section $sectionIndex must be an object';
      final sectionNotes:Dynamic = Reflect.field(section, 'sectionNotes');
      if (!Std.isOfType(sectionNotes, Array)) return 'section $sectionIndex sectionNotes must be an array';
      final notes:Array<Dynamic> = cast sectionNotes;
      for (noteIndex in 0...notes.length)
      {
        final note:Dynamic = notes[noteIndex];
        if (!Std.isOfType(note, Array)) return 'section $sectionIndex note $noteIndex must be an array';
        final values:Array<Dynamic> = cast note;
        if (values.length < 3) return 'section $sectionIndex note $noteIndex needs at least 3 values';
        if (!isFiniteNumber(values[0]) || !isFiniteNumber(values[1])) return 'section $sectionIndex note $noteIndex has invalid time or lane';
        if (values[1] < 0 && values.length < 5) return 'legacy event in section $sectionIndex note $noteIndex needs 5 values';
      }
      if (Reflect.field(section, 'changeBPM') == true && !isPositiveNumber(Reflect.field(section, 'bpm')))
        return 'section $sectionIndex has an invalid BPM change';
    }
    return null;
  }

  /** Check a numeric value that may be zero. */
  static function isFiniteNumber(value:Dynamic):Bool
  {
    if (!Std.isOfType(value, Int) && !Std.isOfType(value, Float)) return false;
    final number:Float = value;
    return Math.isFinite(number);
  }

  /** Check a finite number greater than zero. */
  static function isPositiveNumber(value:Dynamic):Bool
  {
    return isFiniteNumber(value) && (value : Float) > 0;
  }
}
