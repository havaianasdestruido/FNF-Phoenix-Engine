package flixel;

enum FlxType
{
  NONE;
  OBJECT;
  GROUP;
  SPRITEGROUP;
  TILEMAP;
}

class FlxBasic
{
  public var exists:Bool = true;
  public var visible:Bool = true;
  public var active:Bool = true;
  public var alive:Bool = true;
  public var flixelType:FlxType = NONE;
  #if !FLX_NO_RENDER_ORDER
  public var renderOrder:Float = 0;
  #end
  public var cameras(get, set):Array<FlxCamera>;
  var _cameras:Array<FlxCamera>;

  public function new() {}

  public function destroy():Void {}

  public function kill():Void
  {
    alive = false;
    exists = false;
  }

  public function revive():Void
  {
    alive = true;
    exists = true;
  }

  public function update(elapsed:Float):Void {}

  public function draw():Void {}

  function get_cameras():Array<FlxCamera>
  {
    return _cameras;
  }

  function set_cameras(value:Array<FlxCamera>):Array<FlxCamera>
  {
    return _cameras = value;
  }
}
