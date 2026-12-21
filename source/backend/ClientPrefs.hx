package backend;

import backend.Controls.KeyboardScheme;
import Main;
import states.TitleState;
import flixel.input.keyboard.FlxKey;

import objects.Note;
import objects.AlphabetFont;

class ClientPrefs { //default settings if it can't find a save file containing your current settings
	/** Song introduction countdown length. */
	public static var countdownStyle:String = CountdownStyle.NORMAL;
	/** Input behavior for restarting after a game over. */
	public static var deathRestart:String = 'Tap';
	/** Show recent hit timing offsets on the HUD. */
	public static var hitErrorBar:Bool = false;
	/** Automatically preview the selected Freeplay instrumental after a short delay. */
	public static var freeplayAutoPreview:Bool = false;
	/** Maximum automatic Freeplay preview duration in seconds. */
	public static var freeplayPreviewLength:Float = 10;
	//Gameplay Settings
	public static var controllerMode:Bool = false;
	public static var gamepadDeadzone:Float = 0.15;
	public static var androidTVNavigation:Bool = false;
	public static var downScroll:Bool = false;
	public static var middleScroll:Bool = false;
	public static var opponentStrums:Bool = true;
	public static var ghostTapping:Bool = true;
	public static var autoPause:Bool = true;
	/**
	 * Count 3-2-1 after unpausing instead of resuming instantly (Options -> Gameplay).
	 *
	 * The countdown runs only when the song was actually playing (`paused` &&
	 * `!startingSong` && `canResync` && not FFmpeg rendering); anything else
	 * resumes exactly like before. The ticks and the final resume are dispatched
	 * to Lua/Python/HScript as `onResumeCountdownStart` / `onResumeCountdownTick`
	 * / `onResume`, like the other pause events.
	 */
	public static var resumeCountdown:Bool = true;
	public static var complexAccuracy:Bool = false;
	public static var noMarvJudge:Bool = false;
	public static var noReset:Bool = false;
	/** Destructive actions need a held press; off = two separate confirmations instead. */
	public static var holdToConfirm:Bool = true;
	/** Seconds a destructive press must be held (Options -> Visuals and UI). */
	public static var holdToConfirmTime:Float = 0.65;
	public static var antiCheatEnable:Bool = false;
	public static var ezSpam:Bool = false;
	public static var spaceVPose:Bool = true;
	public static var gitarooEasterEgg:Bool = false;
	public static var ghostTapAnim:Bool = true;
	public static var hitsoundVolume:Float = 0;
	public static var hitsoundType:String = 'osu!mania';
	/** Optional beat tick: Off, Count-in or Always (Options -> Gameplay). */
	public static var metronome:String = 'Off';
	// Global song stem volume overrides (Options -> Gameplay Settings). While a toggle is on, its
	// value is forced on every song for that stem -- charts, stages and scripts cannot change it.
	// See play.helpers.PlayStatePlayback for the resolution and the per-frame enforcement.
	public static var overrideInstrumentalVolume:Bool = false;
	public static var instrumentalVolumeOverride:Float = 1;
	public static var overrideVocalsVolume:Bool = false;
	public static var vocalsVolumeOverride:Float = 1;
	// Chart-declared extra vocal stems ("unlimited vocals per strumline"): when on, a chart's
	// `extraVocals` array loads its Voices-*.ogg stems; when off they are skipped entirely,
	// saving the memory on low-end devices. See docs/EXTRA_VOCALS.md.
	public static var extraVocals:Bool = true;
	public static var voiidTrollMode:Bool = false;
	public static var trollMaxSpeed:String = 'Medium';
	public static var missSoundEnabled:Bool = false;
	public static var crossFadeLimit:Null<Int> = 4;
	public static var boyfriendCrossFadeLimit:Null<Int> = 1;
	public static var crossFadeMode:String = 'Mid-Fight Masses';

	//Visuals & UI
	public static var noteSkin:String = 'Default';
	public static var locale:String = 'en';
	public static var splashType:String = 'Default';
	public static var noteSplashes:Bool = true;
	public static var oppNoteSplashes:Bool = true;
	public static var showNPS:Bool = true;
	public static var showComboInfo:Bool = true;
	public static var maxSplashLimit:Int = 16;
	/** Internal marker: first-run performance setup has already been considered. */
	public static var firstRunPerformanceVersion:Int = 0;
	public static var oppNoteAlpha:Float = 0.65;
	/** Opacity multiplier for sustain bodies, independent of note heads and tails. */
	public static var sustainBodyAlpha:Float = 1;
	/**
	 * Darkness of the screen-fixed overlay drawn over the stage and the
	 * characters, so a busy background cannot hide the arrows. 0 = off (the
	 * default) and 0.9 = as dark as the option allows; notes, strums and the
	 * HUD are never dimmed. See `play.helpers.PlayStateStageDim`.
	 */
	public static var stageDim:Float = 0;
	/**
	 * Dark strip behind the player's lanes (Options -> Visuals and UI), 0..1.
	 *
	 * 0 = off (the default). One stretched 1x1 black sprite covering the
	 * player's lanes top to bottom, drawn above the stage and below the notes and
	 * the strums on the notes camera; see `play.helpers.PlayStateLaneUnderlay`.
	 */
	public static var laneUnderlayAlpha:Float = 0;
	public static var hideHud:Bool = false;
	public static var tauntOnGo:Bool = true;
	public static var oldSusStyle:Bool = false;
	public static var showRendered:Bool = false;
	/** Mic'd Up!-inspired animated checker layer used by Phoenix's menu backgrounds. */
	public static var movingMenuCheckerboard:Bool = true;
	/**
	 * Tile the menu checkerboards repeat (Super Secret Debug Menu -> Menu Checker
	 * Texture): an `images/checker*.png` key, so `checker`, `checker_fatty`, ...
	 * See `backend.MenuCheckerTextures` for the rules and `objects.MovingCheckerboard`
	 * for the tiles this build can actually load.
	 */
	public static var menuCheckerTexture:String = MenuCheckerTextures.DEFAULT_KEY;
	/** Menu/UI scale in percent (Options -> Visuals and UI). 100 = original size. */
	public static var uiScalePercent:Int = 100;
	public static var botWatermark:Bool = true;
	public static var missRating:Bool = false;
	/** Doido-style red consecutive-miss numbers, independent of the Miss rating image. */
	public static var doidoMisses:Bool = true;
	public static var noteColorStyle:String = 'Normal';
	public static var noteColorblindPreset:String = 'None';
	public static var laneGlyphs:Bool = false;
	public static var forceLuminanceContrast:Bool = false;
	public static var enableColorShader:Bool = true;
	public static var rateNameStuff:String = 'Quotes';
	public static var timeBarType:String = 'Time Left';
	public static var scoreStyle:String = 'Psych Engine';
	public static var timeBarStyle:String = 'Vanilla';
	public static var healthBarStyle:String = 'Vanilla';
	public static var watermarkStyle:String = 'Vanilla';
	public static var platformWatermark:Bool = true;
	public static var botTxtStyle:String = 'Vanilla';
	public static var strumLitStyle:String = 'Full Anim';
	public static var bfIconStyle:String = 'Default';
	/** Whole health-icon set to draw (Mic'd Up! port); `Default` is the flat `images/icons/` set. */
	public static var iconStyle:String = 'Default';
	public static var ratingType:String = 'Default';
	public static var simplePopups:Bool = false;
	public static var iconBounceType:String = 'New Psych';
	public static var smoothHealth:Bool = true;
	public static var smoothHPBug:Bool = false;
	public static var flashing:Bool = true;
	// Fraction displayed as a percentage in Visuals and UI.
	public static var flashIntensity:Float = 1;
	public static var safeMode:Bool = false;
	public static var showPhotosensitivityWarning:Bool = true;
	public static var saveVersion:Int = 1;
	public static var allow4thWallEffects:Bool = false;
	public static var reducedMotion:Bool = false;
	public static var highContrast:Bool = false;
	public static var dialogueSpeedMult:Float = 1.0;
	public static var dimDialogueBackground:Bool = false;
	public static var instantDialogueAdvance:Bool = false;
	public static var hideDialogueBox:Bool = false;
	public static var camZooms:Bool = true;
	/** Camera effect strength: 0..1, displayed as 0..100% in Visuals and UI. */
	public static var cameraFxIntensity:Float = 1;
	public static var visualBeatIndicator:Bool = false;
	public static var showNotes:Bool = true;
	/** Opt-in perspective for notes/strums only; forces middlescroll for the next song. */
	public static var distantNotes:Bool = false;
	public static var scoreZoom:Bool = true;
	public static var healthBarAlpha:Float = 1;
	public static var showFPS:Bool = true;
	/** Bottom-right commit id + freshness-versus-main watermark (see debug.CommitWatermark). */
	public static var showCommitWatermark:Bool = true;
	public static var show1PercentLows:Bool = false;
	public static var uncappedFps:Bool = false;
	public static var mouseSupport:Bool = true;
	public static var legacyFPSUI:Bool = false;
	public static var botTxtFade:Bool = true;
	public static var pauseMusic:String = 'Tea Time';
	public static var daMenuMusic:String = 'Default';
	/**
	 * Volume of the menu theme (Options -> Visuals and UI), 0..1.
	 *
	 * Menu audio is mixed separately from gameplay audio: this only scales
	 * `FlxG.sound.music` while it plays a menu track, so gameplay stems,
	 * hitsounds and vocals are untouched. The global `FlxG.sound.volume`
	 * (volume keys / sound tray) still multiplies on top of it.
	 * See `backend.MenuMusic` / `backend.MenuMusicLogic`.
	 */
	public static var menuMusicVolume:Float = 1;
	/**
	 * Fade the menu theme out while the loading screen covers the switch into a
	 * song (Options -> Visuals and UI). Off cuts it as soon as the song starts,
	 * which is what every build did before this option existed.
	 */
	public static var menuMusicFade:Bool = true;
	public static var checkForUpdates:Bool = true;
	public static var comboStacking:Bool = true;
	public static var showRamUsage:Bool = true;
	public static var showRamGraph:Bool = false;
	public static var showMaxRamUsage:Bool = true;
	public static var debugInfo:Bool = false;
	public static var frameProfiler:Bool = false;
	public static var tipTexts:Bool = true;
	public static var discordRPC:Bool = true;
	/** Automatically retry disconnected Discord Rich Presence sessions. */
	public static var discordAutoReconnect:Bool = true;
	/** Achievement notification display mode: Full, Compact, or Off. */
	public static var achievementPopups:String = 'Full';
	/** Pause gameplay when a controller disconnects. */
	public static var pauseOnControllerDisconnect:Bool = true;
	public static var peOGCrash:Bool = false;
	//How the alphabet (menu text) is drawn — Options -> Visuals and UI. 'Font' rasterizes
	//glyphs from alphabetFont; 'Image' keeps the classic images/alphabet spritesheet.
	//See objects.AlphabetFont and objects.AlphabetFontRenderer.
	public static var alphabetStyle:String = AlphabetFont.DEFAULT_STYLE;
	public static var alphabetFont:String = AlphabetFont.DEFAULT_FONT;
	public static var alphabetAntialiasing:Bool = true;
	/** Show a circular FlxPieDial in the bottom-left corner on loading screens. */
	public static var loadingPieDial:Bool = true;
	/** Color preset for the bottom-left loading FlxPieDial (Options -> Visuals and UI). */
	public static var loadingPieDialColor:String = LoadingDialLogic.DEFAULT_COLOR;
	/**
	 * Show a pointing-finger sprite next to the hovered or selected menu button,
	 * opt-in via the Super Secret Debug Menu. A new save key avoids inheriting the old default-on setting.
	 */
	public static var debugPointingCursor:Bool = false;
	/** Shape of the pointing cursor (Super Secret Debug Menu). */
	public static var pointingCursorStyle:String = PointingCursorLogic.DEFAULT_STYLE;
	/** Tint of the pointing cursor (Super Secret Debug Menu). */
	public static var pointingCursorColor:String = PointingCursorLogic.DEFAULT_COLOR;

	//Mobile Settings
  public static var respectCutout:Bool = true;
	public static var mobileCAlpha:Float = #if mobile 0.6 #else 0 #end;
	public static var mobileCEx:Bool = false;
  public static var mobileControlScale:Float = 1.0;
	public static var mobileCPlayStateVpad:Bool = false;
	public static var mobileCExTaunt:Bool = true;
	public static var screensaver:Bool = false;
	public static var hitboxType:String = "Gradient";
	public static var hitboxPos:Bool = true;
	// Android-only opt-in: system notifications for engine events (chart backups, crash logs).
	public static var androidNotifications:Bool = false;
	/** Automatic note vibration: Off / Misses / Hits and Misses (Options -> Mobile Options). */
	public static var hapticFeedback:String = HapticFeedback.OFF;

	//Audio
	/**
	 * Options -> Audio -> Master Volume, as a percentage whose `0..1` form is the
	 * slider position on the tray's logarithmic curve (see `backend.VolumeCurve`;
	 * `50%` is a `FlxG.sound.volume` of about `0.03`).
	 *
	 * This is a **mirror**, not a second store: `FlxG.sound.volume` is the real
	 * value, already saved and restored through `flixelSound` and exported in the
	 * `audio` section of a settings backup. The field exists because
	 * `options.Option` binds to a `ClientPrefs` field by name, and it is therefore
	 * kept out of both the save file (`saveBlackList` / `loadBlackList`) and the
	 * backup (`SettingsBackup.NOT_PREFERENCES`). Write it through
	 * `assignMasterVolume()` so the sound system and the field never disagree.
	 */
	public static var masterVolume:Float = 1;
	/**
	 * Options -> Audio -> Mute Audio, mirroring `FlxG.sound.muted` in the same way
	 * `masterVolume` mirrors `FlxG.sound.volume`. Excluded from preference loops via
	 * `saveBlackList` / `loadBlackList` and `SettingsBackup.NOT_PREFERENCES` because
	 * `FlxG.sound.muted` is persisted through `flixelSound` (`muted` + legacy `mute`)
	 * and exported in the `audio` block of settings backups.
	 */
	public static var masterMuted:Bool = false;

	//Graphics
	// Opt in to expanding the viewport; existing 16:9 presentation is the default.
	public static var widescreen:Bool = false;
	public static var lowQuality:Bool = false;
	/**
	 * Memory profile from Options -> Optimization (`Off` / `Low` / `Extreme` /
	 * `Experimental Extreme` / `Arduino Nano R3`).
	 *
	 * A profile is a temporary bundle of appearance/performance preferences plus
	 * a cleanup policy; see `backend.MemoryProfiles` for the definitions and
	 * `backend.LowMemory` for how the player's own values are snapshotted and
	 * restored. The forced values live in the usual fields, so gameplay code
	 * keeps reading `lowQuality`, `shaders`, ... as usual.
	 */
	public static var memoryProfile:String = MemoryProfiles.OFF;
	/**
	 * JSON snapshot of the player's own values for the preferences the active
	 * memory profile manages, written by `backend.LowMemory`. Internal: it is
	 * excluded from the settings backup so importing a backup cannot resurrect
	 * a stale snapshot from another device.
	 */
	public static var memoryProfileBaseline:String = '';
	/**
	 * Legacy switch, now derived from `memoryProfile` by `backend.LowMemory` so
	 * scripts and older mods that check it keep working. Do not set it directly:
	 * choose a profile instead.
	 */
	public static var lowMemoryMode:Bool = false;
	public static var preloadNextSong:Bool = true;
	public static var globalAntialiasing:Bool = true;
	public static var shaders:Bool = true;
	public static var cacheOnGPU:Bool = false;
	public static var dynamicSpawnTime:Bool = false;
	public static var noteSpawnTime:Float = 1;
	public static var resolution:String = '1280x720';
	public static var framerate:Int = 60;
	/**
	 * Framerate for menus, editors and every non-gameplay state (Options -> Graphics).
	 *
	 * Gameplay keeps `framerate`; everything else runs at this rate, so setting
	 * the gameplay cap up to 1000 does not burn battery in the menus. Applied by
	 * `backend.FramerateController` on every state switch. Frame-pacing roadmap:
	 * TODO.md §18.
	 */
	public static var menuFramerate:Int = 60;
	/**
	 * Framerate while the game window is in the background (Options -> Graphics).
	 * Used to be hard-coded to 60 in `states/InitState.hx`
	 * (`FlxG.game.focusLostFramerate`).
	 */
	public static var focusLostFramerate:Int = 60;
	public static var framePacing:Int = 0;
	/**
	 * Window display mode from Options -> Graphics: `Windowed` / `Borderless`
	 * / `Fullscreen`. Desktop-only (see `backend.PlatformSupport`); see
	 * `backend.WindowMode` for how it is applied and persisted.
	 */
	public static var windowMode:String = WindowMode.WINDOWED;

	//Optimization
	/** Opt-in, song-local cosmetic reductions and GC requests during sustained low FPS. */
	public static var adaptivePerformance:Bool = false;
	public static var charsAndBG:Bool = true;
	public static var enableGC:Bool = true;
	public static var opponentLightStrum:Bool = true;
	public static var botLightStrum:Bool = true;
	public static var playerLightStrum:Bool = true;
	public static var ratingPopups:Bool = true;
	public static var comboPopups:Bool = true;
	public static var showMS:Bool = false;
	/** Mic'd Up!-style Early/Late label under the rating popup; off by default. */
	public static var earlyLateRatings:Bool = false;
	/**
	 * Share of the hit window that counts as "on time" for the Early/Late label,
	 * centred on 0 ms. 0.1 = the Mic'd Up! default (inside +-10% no label shows).
	 */
	public static var earlyLateDeadzone:Float = 0.1;
	public static var noSpawnFunc:Bool = false;
	public static var noHitFuncs:Bool = false;
	public static var noSkipFuncs:Bool = false;
	public static var lessBotLag:Bool = false;
	public static var maxNotes:Int = 0;

	//Secret Debug
	public static var noGunsRNG:Bool = false;
	public static var rainbowFPS:Bool = false;
	public static var noRenderGC:Bool = false;

	//Unused
	public static var cursing:Bool = true;
	public static var violence:Bool = true;
	public static var noPausing:Bool = false;

	//Note Colors
	public static var arrowRGB:Array<Array<FlxColor>> = [
		[0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56],
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7],
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447],
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038]];

	//Pixel
	public static var arrowRGBPixel:Array<Array<FlxColor>> = [
		[0xFFE276FF, 0xFFFFF9FF, 0xFF60008D],
		[0xFF3DCAFF, 0xFFF4FFFF, 0xFF003060],
		[0xFF71E300, 0xFFF6FFE6, 0xFF003100],
		[0xFFFF884E, 0xFFFFFAF5, 0xFF6C0000]];

	//Quants
	public static var quantRGB:Array<Array<FlxColor>> = [
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038], //4th
		[0xFF3A48F5, 0xFFFFFFFF, 0xFF0C3D60], //8th
		[0xFFB200FF, 0xFFFFFFFF, 0xFF57007F], //12th
		[0xFFFFD800, 0xFFFFFFFF, 0xFF4D4100], //16th
		[0xFFFF00DC, 0xFFFFFFFF, 0xFF740066], //24th
		[0xFFFF6A00, 0xFFFFFFFF, 0xFF652800], //32nd
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF004B5E], //48th
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447], //64th
		[0xFFFF7F7F, 0xFFFFFFFF, 0xFF592C2C], //96th
		[0xFFD67FFF, 0xFFFFFFFF, 0xFF5F3870], //128th
		[0xFF00FF90, 0xFFFFFFFF, 0xFF003921], //192nd
		[0xFF7F3300, 0xFFFFFFFF, 0xFF401800], //256th
		[0xFF007F0E, 0xFFFFFFFF, 0xFF003404], //384th
		[0xFF230093, 0xFFFFFFFF, 0xFF0F0043], //512th
		[0xFFE7E7E7, 0xFFFFFFFF, 0xFF2A2A2A], //768th
		[0xFF00AB64, 0xFFFFFFFF, 0xFF00321E], //1024th
		[0xFF000000, 0xFFFFFFFF, 0xFF000000], //1536th
		[0xFFA69C52, 0xFFFFFFFF, 0xFF2F2D17], //2048th
		[0xFFFFF9AB, 0xFFFFFFFF, 0xFF45442F], //3072nd
		[0xFFFF6A00, 0xFFFFFFFF, 0xFF652800]]; //6144th


	// Game Renderer
	public static var ffmpegMode:Bool = false;
	public static var targetFPS:Float = 60;
	public static var unlockFPS:Bool = false;
	public static var renderBitrate:Float = 5.0;
	public static var vidEncoder:String = 'libx264';
	public static var oldFFmpegMode:Bool = false;
	public static var lossless:Bool = false;
	public static var quality:Int = 50;
	public static var renderGCRate:Float = 5.0;
	public static var showRemainingTime:Bool = false;
	public static var renderPath:String = 'assets/gameRenders/';

	//Misc
	public static var enablePreReleaseUpdates:Bool = false;
	public static var JSEngineRecharts:Bool = false;
	public static var alwaysTriggerCutscene:Bool = false;
	public static var disableSplash:Bool = true;
	public static var disableAprilFools:Bool = false;
	public static var rainbowTime:Float = 5.0;
	public static var autosaveCharts:Bool = true;
	public static var autosaveTime:Int = 240;
	// Whether this copy claimed the phoenix:// scheme (Windows: Options -> Misc).
	public static var deeplinkEnabled:Bool = false;
	// Opt-in verbose session log (Options -> Misc): disabled by default so a
	// normal session writes nothing to disk (see backend.VLog).
	public static var vlogEnabled:Bool = false;
	// Opt-in step-by-step log of the Lua script pipeline (Options -> Misc);
	// see backend.LuaDiagnostics and docs/LUA_SCRIPT_DEBUGGING.md.
	public static var luaVerbose:Bool = false;

	//Gameplay Modifiers
	public static var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative',
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'randommode' => false,
		'opponentplay' => false,
		'bothSides' => false,
		'opponentdrain' => false,
		'drainlevel' => 1,
		'flip' => false,
		'stairmode' => false,
		'wavemode' => false,
		'onekey' => false,
		'jacks' => 0,
		'randomspeed' => false,
		'randomspeedmin' => 0.5,
		'randomspeedmax' => 2,
		'thetrollingever' => false
	];

	//Gameplay Offset and Window stuff
	public static var ratingOffset:Int = 0;
	public static var accuracyPreset:String = AccuracyPresets.PSYCH;
	public static var perfectWindow:Float = 15.0;
	public static var sickWindow:Float = 45.0;
	public static var goodWindow:Float = 90.0;
	public static var badWindow:Float = 135.0;
	public static var safeFrames:Float = 10.0;
	public static var comboOffset:Array<Int> = [0, 0, 0, 0];
	public static var noteOffset:Int = 0;
	public static var audioLatencyOffset:Float = 0;
	public static var bluetoothAudioOffset:Float = 0;

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_up'		=> [W, UP],
		'note_right'	=> [D, RIGHT],
		'bot_energy'	=> [CONTROL, NONE],

		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_up'			=> [W, UP],
		'ui_right'		=> [D, RIGHT],

		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [R, NONE],

		'volume_mute'	=> [ZERO, NONE],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],

		'debug_1'		=> [SEVEN, NONE],
		'debug_2'		=> [EIGHT, NONE],
		'taunt'		    => [SPACE, NONE],

		// Hardware triggers (Android volume keys) for the note lanes. Unbound by default;
		// values are HardwareKeys.toBind(keyCode) and are only read by PlayStateHardwareInput.
		'hw_note_left'	=> [NONE, NONE],
		'hw_note_down'	=> [NONE, NONE],
		'hw_note_up'	=> [NONE, NONE],
		'hw_note_right'	=> [NONE, NONE]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;

	// i suck at naming things sorry
	private static var importantMap:Map<String, Array<String>> = [
		"saveBlackList" => ["keyBinds", "defaultKeys", "defaultArrowRGB", "defaultPixelRGB", "defaultQuantRGB", "masterVolume", "masterMuted"],
		"flixelSound" => ["volume", "muted"],
		"loadBlackList" => ["keyBinds", "defaultKeys", "defaultArrowRGB", "defaultPixelRGB", "defaultQuantRGB", "masterVolume", "masterMuted"],
	];

	public static var defaultArrowRGB:Array<Array<FlxColor>>;
	public static var defaultPixelRGB:Array<Array<FlxColor>>;
	public static var defaultQuantRGB:Array<Array<FlxColor>>;

	public static function loadDefaultStuff() {
		defaultKeys = keyBinds.copy();
		defaultArrowRGB = arrowRGB.copy();
		defaultPixelRGB = arrowRGBPixel.copy();
		defaultQuantRGB = quantRGB.copy();
	}

	public static function saveSettings() { //changes settings when you exit so that it doesn't reset every time you close the game
		// null code real, from my own mod
		// credits to my friend sanco
		// A memory profile forces some of these fields, so write the player's own
		// values instead of the forced ones, then re-apply the profile below.
		LowMemory.beginSave();
		for (field in Type.getClassFields(ClientPrefs))
		{
			if (Type.typeof(Reflect.field(ClientPrefs, field)) != TFunction)
			{
				// Android-only (cut-out, notifications) or mobile-only (touch
				// controls) values are not written by other builds: the field
				// stays at its default here and whatever another platform saved
				// is left untouched in the shared save file.
				if (!PlatformSupport.supportsPreference(field)) continue;

				if ((RecoveryBoot.freshPrefs || (RecoveryBoot.defaultDisplay && (field == "resolution" || field == "framerate" || field == "menuFramerate" || field == "focusLostFramerate" || field == "widescreen")))) continue;
				if (!importantMap.get("saveBlackList").contains(field))
					Reflect.setField(FlxG.save.data, field, savedValueOf(field));
			}
		}
		LowMemory.endSave();

		if (!RecoveryBoot.freshPrefs)
		{
			for (flixelS in importantMap.get("flixelSound"))
				Reflect.setField(FlxG.save.data, flixelS, Reflect.field(FlxG.sound, flixelS));
			// Keep Flixel's legacy `mute` key synchronized with `muted`.
			FlxG.save.data.mute = FlxG.sound.muted;
		}

		#if ACHIEVEMENTS_ALLOWED Achievements.save(); #end
		PlayerStats.save(false);
		FlxG.save.flush();

		if (RecoveryBoot.freshPrefs) return;
		var save:FlxSave = new FlxSave();
		save.bind('controls_v2', CoolUtil.getSavePath()); // Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		// `data` is null only when the host gave us nothing at all; FlxSave keeps an
		// in-memory bag otherwise, so the key binds survive until the game closes.
		if (save.data != null) {
			save.data.customControls = keyBinds;
			save.flush();
		}
		FlxG.log.add("Settings saved!");
	}

	/**
	 * What a preference is written to the save file as: its live value, except
	 * while a `--fps=<n>` launch option is still the rate in force
	 * (`backend.CommandLine.savedFramerate`). A session override must not be
	 * baked in as a choice the player never made — and the moment they pick a
	 * rate in Options -> Graphics the live value differs from the override, so
	 * their choice is what gets saved.
	 *
	 * @param field A `ClientPrefs` static field name, from the save loop above.
	 * @return The value to persist for that field.
	 */
	private static function savedValueOf(field:String):Dynamic
	{
		final live:Dynamic = Reflect.field(ClientPrefs, field);
		final requestedFps:Null<Int> = CommandLine.framerateOverride();
		if (field == "framerate" && requestedFps != null && CommandLine.savedFramerate != null && live == requestedFps)
			return CommandLine.savedFramerate;
		return live;
	}

	/**
	 * Mirrors `FlxG.sound.volume` into `masterVolume`, the field the
	 * Options -> Audio row is bound to.
	 *
	 * Called on load, after a backup import, and every frame by the options menu,
	 * so the row follows the volume keys and the tray instead of showing a stale
	 * number. A muted game still reports its volume: unmuting restores it, and the
	 * row would be useless if it snapped to 0%.
	 */
	public static function syncMasterVolume():Void {
		masterVolume = VolumeCurve.toPercent(FlxG.sound.volume);
		masterMuted = FlxG.sound.muted;
	}

	/** Mirrors `FlxG.sound.muted` into `masterMuted` for Options -> Audio / Misc. */
	public static function syncMasterMuted():Void {
		masterMuted = FlxG.sound.muted;
	}

	/** `Option.readValue` for the live Mute Audio checkbox rows. */
	public static function readMasterMuted():Dynamic {
		syncMasterMuted();
		return masterMuted;
	}

	/**
	 * Applies a mute toggle from Options -> Audio / Misc to `FlxG.sound.muted`,
	 * notifies `volumeHandler`, and pops the sound tray (`silent = true` on mute).
	 */
	public static function assignMasterMuted(muted:Bool):Void {
		final target:Bool = (muted == true);
		if (FlxG.sound.muted == target)
		{
			syncMasterMuted();
			return;
		}
		FlxG.sound.muted = target;
		syncMasterMuted();
		if (FlxG.sound.volumeHandler != null)
			FlxG.sound.volumeHandler(FlxG.sound.muted ? 0 : FlxG.sound.volume);
		FlxG.sound.showSoundTray(!FlxG.sound.muted);
	}

	/** Clamps `gamepadDeadzone` and applies it to `FlxG.gamepads.globalDeadZone`. */
	public static function applyGamepadDeadzone():Void {
		gamepadDeadzone = GamepadDeadzone.clamp(gamepadDeadzone);
		if (FlxG.gamepads != null)
			FlxG.gamepads.globalDeadZone = gamepadDeadzone;
	}

	/**
	 * `Option.readValue` for the master volume rows: refreshes the mirror from
	 * `FlxG.sound.volume` and returns it, so the label follows the volume keys,
	 * the tray and any script instead of showing the value the menu was built
	 * with. The menu calls this every frame (`BaseOptionsMenu.refreshLiveOptions`).
	 */
	public static function readMasterVolume():Dynamic {
		syncMasterVolume();
		return masterVolume;
	}

	/**
	 * Stores a slider position (0..1, Options -> Audio) into `FlxG.sound.volume`.
	 *
	 * `FlxG.sound.volume` is already saved through `flixelSound`, so nothing is
	 * written here. Unmuting and popping the tray matches what the volume keys do,
	 * which gives a gamepad/touchscreen player the same feedback (and the same
	 * `Volup`/`Voldown` cue) the keys give.
	 */
	public static function assignMasterVolume(percent:Float):Void {
		final previous:Float = FlxG.sound.volume;
		FlxG.sound.muted = false;
		FlxG.sound.volume = VolumeCurve.toVolume(percent);
		syncMasterVolume();

		// Holding a direction calls this every frame; popping the tray (and its
		// click) for every one of those would be noise, so only a change worth a
		// press shows it.
		final moved:Float = Math.abs(masterVolume - VolumeCurve.toPercent(previous));
		if (moved >= TRAY_FEEDBACK_STEP) FlxG.sound.showSoundTray(FlxG.sound.volume > previous);
	}

	/** Smallest slider change that pops the sound tray; one press of the row. */
	static inline var TRAY_FEEDBACK_STEP:Float = 0.02;

  public static function loadPrefs() { //loads settings if it finds a save file containing the settings
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end

		for (field in Type.getClassFields(ClientPrefs))
		{
			if (Type.typeof(Reflect.field(ClientPrefs, field)) != TFunction)
			{
				// Platform-only settings keep their class default on targets
				// they do not belong to (see backend.PlatformSupport).
				if (!PlatformSupport.supportsPreference(field)) continue;

				if (!importantMap.get("loadBlackList").contains(field))
				{
					var defaultValue:Dynamic = Reflect.field(ClientPrefs, field);
					var flxProp:Dynamic = (RecoveryBoot.defaultDisplay && (field == "resolution" || field == "framerate" || field == "menuFramerate" || field == "focusLostFramerate" || field == "widescreen")) ? null : Reflect.field(FlxG.save.data, field);
					Reflect.setField(ClientPrefs, field, (flxProp != null ? flxProp : defaultValue));

					if (field == "showFPS" && Main.fpsVar != null)
						Main.fpsVar.visible = showFPS;

					if (field == "showCommitWatermark" && Main.commitWatermark != null)
						Main.commitWatermark.visible = showCommitWatermark;

				}
			}
		}

    // A hand-edited/old save can contain an absurd or non-numeric framerate;
    // clamp it (and the two siblings) to the supported band before anything
    // reads it. `uncappedFps` is already loaded at this point, so the cap is
    // the final one.
    framerate = FramerateMath.clamp(framerate, uncappedFps);
    menuFramerate = FramerateMath.clamp(menuFramerate, uncappedFps);
    focusLostFramerate = FramerateMath.clamp(focusLostFramerate, uncappedFps);
    // `--fps=<n>` (backend.CommandLine, docs/CLI.md) overrides the gameplay rate
    // for this session. The player's own number is remembered so saveSettings()
    // writes that back instead: a launch option is not a preference change, the
    // same rule backend.LowMemory.beginSave() applies to a forced memory
    // profile. Menus keep `menuFramerate`.
    final requestedFps:Null<Int> = CommandLine.framerateOverride();
    if (requestedFps != null)
    {
      CommandLine.savedFramerate = framerate;
      framerate = FramerateMath.clamp(requestedFps, uncappedFps);
    }
    // Apply the saved gameplay rate now that every field (including
    // `uncappedFps`, which the cap depends on) is final. Menu screens apply
    // `menuFramerate` when they are created; see backend.FramerateController.
    FramerateController.apply(framerate);

    // A hand-edited/old save can contain an absurd or non-numeric hold time.
    // The guard clamps at use time already; keep the Options display valid too.
    holdToConfirmTime = HoldToConfirmLogic.holdSeconds(holdToConfirmTime);

    // Same for the menu music volume: a corrupted save must not mute the menus.
    menuMusicVolume = MenuMusicLogic.volume(menuMusicVolume);

    // A save can name a checker tile that is not `checker`/`checker_*` (or that
    // another build removed); the menus must still have a tile to repeat.
    menuCheckerTexture = MenuCheckerTextures.normalize(menuCheckerTexture);

    // Keep the loading dial color on a known preset if the save was edited.
    loadingPieDialColor = LoadingDialLogic.normalizeColor(loadingPieDialColor);

    // Same for the pointing-finger cursor ported from the HaxeFlixel Cursor demo.
    pointingCursorStyle = PointingCursorLogic.normalizeStyle(pointingCursorStyle);
    pointingCursorColor = PointingCursorLogic.normalizeColor(pointingCursorColor);

    noteColorblindPreset = Accessibility.normalizePreset(noteColorblindPreset);
    accuracyPreset = AccuracyPresets.detect(perfectWindow, sickWindow, goodWindow, badWindow, safeFrames);
    applyGamepadDeadzone();
    objects.NoteColors.invalidateCache();

    // Android owns the display cut-out policy; other builds do not even
    // compile that code path in (see applyCutoutPreference()).
    #if android
    if (FlxG.save.data.androidTVNavigation == null && TouchlessUI.isHardwareTouchless())
    {
      androidTVNavigation = true;
      FlxG.save.data.androidTVNavigation = true;
      FlxG.save.flush();
    }
    applyCutoutPreference();
    #end
    applyWidescreenPreference();
    applyWindowModePreference();

		for (flixelS in importantMap.get("flixelSound"))
		{
			var flxProp:Dynamic = Reflect.field(FlxG.save.data, flixelS);
			if (flxProp != null)
				Reflect.setField(FlxG.sound, flixelS, flxProp);
		}
		if (Reflect.field(FlxG.save.data, "muted") == null && Reflect.field(FlxG.save.data, "mute") != null)
			FlxG.sound.muted = (Reflect.field(FlxG.save.data, "mute") == true);
		if (FlxG.sound.volumeHandler != null)
			FlxG.sound.volumeHandler(FlxG.sound.muted ? 0 : FlxG.sound.volume);
		syncMasterVolume();
		syncMasterMuted();

		#if DISCORD_ALLOWED DiscordClient.check(); #end

		var save:FlxSave = new FlxSave();
		save.bind('controls_v2', CoolUtil.getSavePath());
		// No storage on this host (e.g. Ruffle) still yields an in-memory bag,
		// just empty, so the built-in defaults are kept.
		if (save.data != null && save.data.customControls != null)
		{
			var loadedControls:Map<String, Array<FlxKey>> = save.data.customControls;
			for (control => keys in loadedControls)
			{
				keyBinds.set(control, keys);
			}
			reloadControls();
		}

		// Options -> Optimization -> Memory Profile. Runs before the first screen
		// so it already sees the forced values.
		LowMemory.applyFromPrefs();

		// Existing saves are left untouched. A truly empty install gets a
		// hardware-aware, editable starter setup before the first screen exists.
		FirstRunPerformance.applyOnFirstRun();
	}

	/**
	 * Reads one saved boolean straight from `funkin.sol`.
	 *
	 * `Main` has to know a couple of opt-in flags (the vlog, ...) before
	 * `InitState` binds `FlxG.save` and `loadPrefs()` runs, so this opens the
	 * same save file ahead of time instead of waiting for the full load. Any
	 * problem (missing file, web storage blocked, ...) yields `defaultValue`.
	 */
	public static function readSavedBool(field:String, defaultValue:Bool = false):Bool {
		try {
			final save:FlxSave = new FlxSave();
			if (!save.bind('funkin', CoolUtil.getSavePath())) return defaultValue;
			final value:Dynamic = Reflect.field(save.data, field);
			return (value == null) ? defaultValue : (value == true);
		} catch (_:Dynamic) return defaultValue;
	}

	/**
	 * Reads one saved value straight from `funkin.sol` as a string.
	 *
	 * Mirrors {@link readSavedBool}: `Main` needs the saved window mode before
	 * `InitState` binds `FlxG.save` and `loadPrefs()` runs, so this opens the
	 * same save file ahead of time. Any problem yields `defaultValue`.
	 */
	public static function readSavedString(field:String, defaultValue:String = ''):String {
		try {
			final save:FlxSave = new FlxSave();
			if (!save.bind('funkin', CoolUtil.getSavePath())) return defaultValue;
			final value:Dynamic = Reflect.field(save.data, field);
			return (value == null) ? defaultValue : Std.string(value);
		} catch (_:Dynamic) return defaultValue;
	}

  // Android fullscreen/cut-out handling is compiled only into Android builds,
  // so desktop/web/Flash builds carry none of that platform code. Callers gate
  // the call with `#if android` as well.
  #if android
  /** Apply immediately; Android owns window layout and inset recomputation. */
  public static function applyCutoutPreference():Void {
    android.platform.AndroidDisplay.setCutoutMode(respectCutout ? "never" : "always");
  }
  #end

  /** Re-measure the live window after loading or changing the widescreen option. */
  public static function applyWidescreenPreference():Void {
    // During InitState.loadPrefs() Main has not installed the scale mode yet.
    if (FlxG.game != null && Std.isOfType(FlxG.scaleMode, flixel.system.scaleModes.PhoenixScaleMode))
      @:privateAccess FlxG.game.onResize(null);
  }

  /**
   * Push the saved window mode to the native window after loading the
   * preferences (and after an imported backup). Borderless goes through
   * `lime.ui.Window.borderless` and fullscreen through `FlxG.fullscreen`; see
   * `backend.WindowMode`.
   */
  public static function applyWindowModePreference():Void
  {
    // A hand-edited save can hold an unknown spelling; normalize it so the
    // option row, the save file and the window all agree.
    windowMode = WindowMode.normalize(windowMode);
    // `--windowed` / `--fullscreen` / `--borderless` (backend.CommandLine,
    // docs/CLI.md) drive the window for this session only: `windowMode` above
    // stays what is saved, so Options keeps showing the player's own choice and
    // nothing is written back. `WindowMode.apply` never saves.
    final requestedMode:String = CommandLine.windowModeOverride();
    WindowMode.apply(requestedMode.length > 0 ? requestedMode : windowMode);
  }

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic):Dynamic {
		return (gameplaySettings.exists(name) ? gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadControls() {
		PlayerSettings.player1.controls.setKeyboardScheme(KeyboardScheme.Solo);

		TitleState.muteKeys = copyKey(keyBinds.get('volume_mute'));
		TitleState.volumeDownKeys = copyKey(keyBinds.get('volume_down'));
		TitleState.volumeUpKeys = copyKey(keyBinds.get('volume_up'));
		FlxG.sound.muteKeys = TitleState.muteKeys;
		FlxG.sound.volumeDownKeys = TitleState.volumeDownKeys;
		FlxG.sound.volumeUpKeys = TitleState.volumeUpKeys;
		// A rebound volume key must not leave the Options row on an old number.
		syncMasterVolume();
	}
	public static function copyKey(arrayToCopy:Array<FlxKey>):Array<FlxKey> {
		var copiedArray:Array<FlxKey> = arrayToCopy.copy();
		var i:Int = 0;
		var len:Int = copiedArray.length;

		while (i < len) {
			if(copiedArray[i] == NONE) {
				copiedArray.remove(NONE);
				--i;
			}
			i++;
			len = copiedArray.length;
		}
		return copiedArray;
	}
}

