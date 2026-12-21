/** Guards the script text sizing callback surface and its FlxText targets. */
class TextCallbacksSpec
{
  /** Assert a source contract remains present. */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'Assertion failed: $label';
  }

  /** Run the text callback contract assertions. */
  static function main():Void
  {
    final source:String = sys.io.File.getContent('source/psychlua/callbacks/TextCallbacks.hx');
    check(source.indexOf('registerFunction("setTextHeight"') >= 0, 'height callback is registered');
    check(source.indexOf('obj.fieldHeight = height;') >= 0, 'height callback updates FlxText fieldHeight');
    check(source.indexOf('registerFunction("setTextAutoSize"') >= 0, 'autosize callback is registered');
    check(source.indexOf('obj.autoSize = autoSize;') >= 0, 'autosize callback updates FlxText autoSize');
    check(source.indexOf('setTextHeight | Object ') >= 0, 'missing height tag is reported');
    check(source.indexOf('setTextAutoSize | Object ') >= 0, 'missing autosize tag is reported');
    Sys.println('TextCallbacksSpec: PASS');
  }
}
