package modchart;

/**
 * Beat-sorted event list. Events are kept sorted by beat on insert, so a
 * `set`/`ease`/`callback` at a past beat still resolves in song order.
 */
class ModchartEventManager
{
	var events:Array<ModchartEvent> = [];

	/** Reusable per-frame iteration snapshot so `update` avoids per-frame array allocations. */
	var snapshot:Array<ModchartEvent> = [];

	/** Re-entrancy guard falling back to a temporary snapshot if a callback calls `update`. */
	var updating:Bool = false;

	/** Creates an empty beat-sorted timeline event manager. */
	public function new()
	{
	}

	/**
	 * Inserts `event` in non-decreasing beat order while preserving FIFO order for ties.
	 *
	 * @param event Timeline event to schedule.
	 */
	public function add(event:ModchartEvent):Void
	{
		final len:Int = events.length;
		if (len == 0 || !(events[len - 1].beat > event.beat))
		{
			events.push(event);
			return;
		}
		var lo:Int = 0;
		var hi:Int = len;
		while (lo < hi)
		{
			final mid:Int = (lo + hi) >> 1;
			if (!(events[mid].beat > event.beat))
				lo = mid + 1;
			else
				hi = mid;
		}
		events.insert(lo, event);
	}

	/**
	 * Advances every event and drops the ones that finished in a single in-place pass.
	 *
	 * A snapshot buffer is iterated so a callback that schedules more events (or resets
	 * the modchart) cannot corrupt the loop.
	 *
	 * @param curBeat Current song beat.
	 * @param store Target modifier percent store.
	 */
	public function update(curBeat:Float, store:PercentStore):Void
	{
		final len:Int = events.length;
		if (len == 0)
			return;

		final snap:Array<ModchartEvent> = updating ? [] : snapshot;
		final wasUpdating:Bool = updating;
		updating = true;
		snap.resize(len);
		for (i in 0...len)
			snap[i] = events[i];

		for (i in 0...len)
		{
			final event:ModchartEvent = snap[i];
			snap[i] = null;
			event.update(curBeat, store);
		}
		snap.resize(0);
		updating = wasUpdating;

		final currentLen:Int = events.length;
		var write:Int = 0;
		for (read in 0...currentLen)
		{
			final event:ModchartEvent = events[read];
			if (!event.fired || event.kind == REPEATER)
			{
				if (write != read)
					events[write] = event;
				write++;
			}
		}
		if (write < currentLen)
			events.resize(write);
	}

	/** Removes all scheduled events from the timeline. */
	public function clear():Void
	{
		events = [];
	}

	/**
	 * Returns the number of currently active/pending timeline events.
	 *
	 * @return Event count.
	 */
	public function count():Int
	{
		return events.length;
	}

	/**
	 * Returns the underlying beat-sorted event array.
	 *
	 * @return Live event list.
	 */
	public function list():Array<ModchartEvent>
	{
		return events;
	}
}
