import data.ChartValidation;

/** Checks chart validation before legacy conversion and gameplay indexing. */
class ChartValidationSpec
{
  /** Run chart validation cases. */
  static function main():Void
  {
    check(ChartValidation.error({bpm:120, notes:[{sectionNotes:[[0, 1, 0]], changeBPM:false}]}) == null, 'valid chart');
    check(ChartValidation.error(null) != null, 'null root rejected');
    check(ChartValidation.error({bpm:120}) != null, 'missing notes rejected');
    check(ChartValidation.error({bpm:0, notes:[]}) != null, 'zero BPM rejected');
    check(ChartValidation.error({bpm:Math.NaN, notes:[]}) != null, 'NaN BPM rejected');
    check(ChartValidation.error({bpm:120, notes:null}) != null, 'null notes rejected');
    check(ChartValidation.error({bpm:120, notes:[{sectionNotes:null}]}) != null, 'null section notes rejected');
    check(ChartValidation.error({bpm:120, notes:[{sectionNotes:[[0, 1]]}]}) != null, 'short note rejected');
    check(ChartValidation.error({bpm:120, notes:[{sectionNotes:[[0, -1, 0]]}]}) != null, 'short legacy event rejected');
    check(ChartValidation.error({bpm:120, notes:[{changeBPM:true, bpm:0, sectionNotes:[]}]}) != null, 'invalid section BPM rejected');
    Sys.println('ChartValidationSpec: PASS');
  }

  /** Require a condition to hold. */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'FAIL: $label';
  }
}
