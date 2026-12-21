package backend;

/** Computes the player-controlled opacity multiplier for sustain bodies. */
class SustainOpacity
{
  /** Returns a bounded multiplier for a note segment.
   * @param sustain Whether this is a sustain segment.
   * @param end Whether this is the end cap.
   * @param opacity Requested body opacity.
   * @return The multiplier to apply alongside mod and receptor alpha.
   */
  public static inline function multiplier(sustain:Bool, end:Bool, opacity:Float):Float
  {
    if (!sustain || end || Math.isNaN(opacity)) return 1;
    return Math.max(0, Math.min(1, opacity));
  }
}
