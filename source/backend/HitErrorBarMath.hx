package backend;

/** Pure math used to place timing offsets on the hit error bar. */
class HitErrorBarMath
{
  /** Number of recent hits retained by the HUD. */
  public static inline final CAPACITY:Int = 15;
  /** Horizontal width of the HUD scale in pixels. */
  public static inline final WIDTH:Int = 240;

  /**
   * Map a signed millisecond offset to a clamped horizontal position.
   * Positive offsets are early and appear to the left of centre.
   * @param offset Hit timing offset in milliseconds.
   * @param window Absolute offset represented by either end of the scale.
   * @param left Left edge of the scale.
   * @return Pixel position for a four-pixel marker.
   */
  public static function markerX(offset:Float, window:Float, left:Float):Float
  {
    final safeWindow = window > 0 && Math.isFinite(window) ? window : 1.0;
    final safeOffset = Math.isFinite(offset) ? offset : 0.0;
    final ratio = Math.max(-1, Math.min(1, safeOffset / safeWindow));
    return left + WIDTH / 2 - ratio * (WIDTH / 2 - 2) - 2;
  }

  /**
   * Return the first source index for the visible recent offsets.
   * @param length Total number of recorded offsets.
   * @return First visible index, or zero for empty input.
   */
  public static function firstVisibleIndex(length:Int):Int
  {
    return Std.int(Math.max(0, length - CAPACITY));
  }

  /**
   * Describe the signed timing offset for the label.
   * @param offset Hit timing offset in milliseconds.
   * @return Human-readable timing label.
   */
  public static function label(offset:Float):String
  {
    final safeOffset = Math.isFinite(offset) ? offset : 0.0;
    final kind = safeOffset > 0 ? 'Early' : safeOffset < 0 ? 'Late' : 'Perfect';
    return kind + ' ' + Math.round(Math.abs(safeOffset)) + ' ms';
  }
}
