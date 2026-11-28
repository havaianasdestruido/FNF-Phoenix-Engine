package flixel;

private class FlxLogStub
{
  public function new() {}

  public function warn(msg:Dynamic):Void {}
}

private class FlxRandomStub
{
  public function new() {}

  public function getObject<T>(arr:Array<T>, startIndex:Int = 0, ?endIndex:Int):T
  {
    return arr != null && arr.length > startIndex ? arr[startIndex] : null;
  }
}

class FlxG
{
  public static var log:FlxLogStub = new FlxLogStub();
  public static var random:FlxRandomStub = new FlxRandomStub();
}
