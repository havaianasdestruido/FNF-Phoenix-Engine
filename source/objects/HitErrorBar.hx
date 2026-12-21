package objects;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import backend.HitErrorBarMath;

/** Displays the most recent player timing offsets on the HUD. */
class HitErrorBar extends FlxSpriteGroup
{
  /** Maximum number of visible hits. */
  static inline final CAPACITY:Int = HitErrorBarMath.CAPACITY;
  /** Width of the timing scale in pixels. */
  static inline final WIDTH:Int = HitErrorBarMath.WIDTH;
  /** Recorded offsets shared with the results screen. */
  final offsets:Array<Float>;
  /** Dots ordered from oldest to newest. */
  final dots:Array<FlxSprite> = [];
  /** Numeric display of the most recent offset. */
  final label:FlxText;
  /** Number of offsets drawn on the previous update. */
  var drawn:Int = -1;
  /** Timing window in milliseconds. */
  final window:Float;

  /**
   * Create a timing scale beneath the receptors.
   * @param offsets Player hit offsets, positive for early hits.
   * @param window Maximum displayed absolute offset in milliseconds.
   * @param downScroll Whether receptors are at the bottom.
   */
  public function new(offsets:Array<Float>, window:Float, downScroll:Bool)
  {
    super();
    this.offsets = offsets;
    this.window = Math.max(1, window);
    final left = (FlxG.width - WIDTH) / 2;
    final top = downScroll ? FlxG.height - 180 : 150;
    final background = new FlxSprite(left, top).makeGraphic(WIDTH, 8, 0xAA161620);
    background.scrollFactor.set();
    add(background);
    final centre = new FlxSprite(left + WIDTH / 2 - 1, top - 3).makeGraphic(2, 14, 0xFF66DD88);
    centre.scrollFactor.set();
    add(centre);
    for (i in 0...CAPACITY)
    {
      final dot = new FlxSprite().makeGraphic(4, 12, 0xFFFFFFFF);
      dot.y = top - 2;
      dot.scrollFactor.set();
      dot.visible = false;
      dots.push(dot);
      add(dot);
    }
    label = new FlxText(left, top + 12, WIDTH, "", 12);
    label.setFormat(null, 12, 0xFFFFFFFF, "center", OUTLINE, 0xFF000000);
    label.scrollFactor.set();
    add(label);
  }

  /** Refresh the scale when a new player hit is recorded. */
  override public function update(elapsed:Float):Void
  {
    super.update(elapsed);
    if (drawn == offsets.length) return;
    drawn = offsets.length;
    final count = Std.int(Math.min(CAPACITY, offsets.length));
    final left = (FlxG.width - WIDTH) / 2;
    for (i in 0...CAPACITY)
    {
      final dot = dots[i];
      dot.visible = i < count;
      if (!dot.visible) continue;
      final offset = offsets[offsets.length - count + i];
      dot.x = HitErrorBarMath.markerX(offset, window, left);
      dot.color = offset > 0 ? 0xFF77AAFF : offset < 0 ? 0xFFFF7777 : 0xFF66DD88;
      dot.alpha = 0.35 + 0.65 * (i + 1) / count;
    }
    if (count > 0)
    {
      final offset = offsets[offsets.length - 1];
      label.text = HitErrorBarMath.label(offset);
    }
    else label.text = "";
  }
}
