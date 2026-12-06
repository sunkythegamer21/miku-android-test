package touch;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Graphics;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;

private typedef Btn =
{
	var id:String;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var key:Int; // keyCode that gets dispatched while the button is held
	var circle:Bool;
	var color:Int;
	var pressed:Bool;
}

/**
 * On-screen controls drawn above the game (plain OpenFL, so they survive state changes).
 *
 * Instead of touching every state, the buttons dispatch real KeyboardEvents on the stage
 * (arrows / ENTER / ESC). Flixel's FlxG.keys, the Controls action set and PlayState's own
 * KEY_DOWN / KEY_UP listeners therefore react exactly as if a keyboard was used.
 *
 * Two modes:
 *  - GAME: while PlayState is running -> 4 lanes (hitbox) or 4 buttons + a pause button.
 *  - MENU: everywhere else          -> D-pad + A (accept) / B (back).
 */
class TouchControls extends Sprite
{
	public static var instance:TouchControls;

	/** Set by the options screen to preview/test the gameplay layout. */
	public static var forceGame:Bool = false;

	static inline var KEY_LEFT:Int = 37;
	static inline var KEY_UP:Int = 38;
	static inline var KEY_RIGHT:Int = 39;
	static inline var KEY_DOWN:Int = 40;
	static inline var KEY_ENTER:Int = 13;
	static inline var KEY_ESCAPE:Int = 27;

	static inline var MODE_GAME:Int = 1;
	static inline var MODE_MENU:Int = 2;

	// FNF note colours: left, down, up, right
	static var LANE_COLORS:Array<Int> = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
	static var LANE_KEYS:Array<Int> = [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT];

	var points:Map<Int, {x:Float, y:Float}> = new Map();
	var buttons:Array<Btn> = [];
	var down:Map<Int, Bool> = new Map(); // keyCodes that are currently "held" on the stage
	var lastSig:String = "";
	var dirty:Bool = true;
	var mode:Int = MODE_MENU;
	var labelA:TextField;
	var labelB:TextField;

	public static function init():Void
	{
		if (instance != null)
			return;
		instance = new TouchControls();
		Lib.current.addChild(instance);
	}

	function new()
	{
		super();
		mouseEnabled = false;
		mouseChildren = false;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;

		labelA = makeLabel("A");
		labelB = makeLabel("B");
		addChild(labelA);
		addChild(labelB);

		var st = Lib.current.stage;
		st.addEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin);
		st.addEventListener(TouchEvent.TOUCH_MOVE, onTouchMove);
		st.addEventListener(TouchEvent.TOUCH_END, onTouchEnd);
		st.addEventListener(Event.DEACTIVATE, onDeactivate);
		st.addEventListener(Event.ENTER_FRAME, onFrame);
	}

	function makeLabel(text:String):TextField
	{
		var t = new TextField();
		t.selectable = false;
		t.mouseEnabled = false;
		t.autoSize = TextFieldAutoSize.LEFT;
		t.defaultTextFormat = new TextFormat(null, 32, 0xFFFFFF, true);
		t.text = text;
		t.visible = false;
		return t;
	}

	// ------------------------------------------------------------------ input

	function onTouchBegin(e:TouchEvent):Void
	{
		points.set(e.touchPointID, {x: e.stageX, y: e.stageY});
		refresh();
	}

	function onTouchMove(e:TouchEvent):Void
	{
		if (!points.exists(e.touchPointID))
			return;
		points.set(e.touchPointID, {x: e.stageX, y: e.stageY});
		refresh();
	}

	function onTouchEnd(e:TouchEvent):Void
	{
		points.remove(e.touchPointID);
		refresh();
	}

	function onDeactivate(_):Void
	{
		releaseAll();
	}

	function releaseAll():Void
	{
		points = new Map();
		refresh();
	}

	static function hit(b:Btn, px:Float, py:Float):Bool
	{
		if (b.circle)
		{
			var cx = b.x + b.w / 2;
			var cy = b.y + b.h / 2;
			var r = b.w / 2 * 1.15; // slightly generous so thumbs don't miss
			return (px - cx) * (px - cx) + (py - cy) * (py - cy) <= r * r;
		}
		return px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h;
	}

	/** Recomputes which buttons are held and dispatches the matching key events. */
	function refresh():Void
	{
		var want:Map<Int, Bool> = new Map();
		var changed = false;

		for (b in buttons)
		{
			var was = b.pressed;
			b.pressed = false;
			for (p in points)
			{
				if (hit(b, p.x, p.y))
				{
					b.pressed = true;
					break;
				}
			}
			if (b.pressed)
				want.set(b.key, true);
			if (was != b.pressed)
				changed = true;
		}

		var released:Array<Int> = [];
		for (k in down.keys())
			if (!want.exists(k))
				released.push(k);
		for (k in released)
		{
			down.remove(k);
			send(false, k);
		}

		for (k in want.keys())
		{
			if (!down.exists(k))
			{
				down.set(k, true);
				send(true, k);
				vibrate();
			}
		}

		if (changed)
			dirty = true;
	}

	function send(isDown:Bool, key:Int):Void
	{
		var st = Lib.current.stage;
		if (st == null)
			return;
		st.dispatchEvent(new KeyboardEvent(isDown ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, true, false, 0, key));
	}

	function vibrate():Void
	{
		#if (android || ios)
		if (TouchConfig.haptics)
			lime.ui.Haptic.vibrate(0, 18);
		#end
	}

	// ----------------------------------------------------------------- layout

	function currentMode():Int
	{
		if (forceGame)
			return MODE_GAME;

		var st = FlxG.state;
		if (st != null && Type.getClass(st) == PlayState && st.subState == null)
		{
			var ps = PlayState.instance;
			if (ps != null)
			{
				var cutscene = false;
				@:privateAccess cutscene = ps.inCutscene;
				if (!cutscene)
					return MODE_GAME;
			}
		}
		return MODE_MENU;
	}

	function onFrame(_):Void
	{
		var m = currentMode();
		var sw = Lib.current.stage.stageWidth;
		var sh = Lib.current.stage.stageHeight;
		var sig = m + "|" + sw + "x" + sh + "|" + TouchConfig.signature();

		if (sig != lastSig)
		{
			lastSig = sig;
			releaseAll(); // never leave a key stuck when the layout changes
			mode = m;
			layout(sw, sh);
			dirty = true;
		}

		if (dirty)
		{
			dirty = false;
			redraw();
		}
	}

	function add4(id:String, x:Float, y:Float, w:Float, h:Float, key:Int, circle:Bool, color:Int):Void
	{
		buttons.push({
			id: id,
			x: x,
			y: y,
			w: w,
			h: h,
			key: key,
			circle: circle,
			color: color,
			pressed: false
		});
	}

	function layout(sw:Float, sh:Float):Void
	{
		buttons = [];
		labelA.visible = false;
		labelB.visible = false;

		var unit = Math.min(sw, sh);

		if (mode == MODE_GAME)
		{
			// pause button first so it wins over a full-height hitbox
			var ps = unit * 0.10;
			add4("pause", sw - ps - unit * 0.03, unit * 0.03, ps, ps, KEY_ENTER, true, 0xFFFFFF);

			if (TouchConfig.style == TouchConfig.STYLE_HITBOX)
			{
				var h = sh * TouchConfig.hitboxHeight;
				var w = sw / 4;
				for (i in 0...4)
					add4("lane" + i, i * w, sh - h, w, h, LANE_KEYS[i], false, LANE_COLORS[i]);
			}
			else
			{
				var s = unit * 0.26 * TouchConfig.buttonScale;
				var gap = s * 0.12;
				var x0 = (sw - (4 * s + 3 * gap)) / 2;
				var y = sh - s - sh * 0.04;
				for (i in 0...4)
					add4("btn" + i, x0 + i * (s + gap), y, s, s, LANE_KEYS[i], false, LANE_COLORS[i]);
			}
		}
		else if (TouchConfig.menuPad)
		{
			var u = unit * 0.14 * TouchConfig.buttonScale;
			var m = u * 0.4;
			var swap = TouchConfig.swapPad;

			// D-pad
			var cx = swap ? sw - m - 1.5 * u : m + 1.5 * u;
			var cy = sh - m - 1.5 * u;
			add4("up", cx - u / 2, cy - 1.5 * u, u, u, KEY_UP, false, 0xFFFFFF);
			add4("down", cx - u / 2, cy + 0.5 * u, u, u, KEY_DOWN, false, 0xFFFFFF);
			add4("left", cx - 1.5 * u, cy - u / 2, u, u, KEY_LEFT, false, 0xFFFFFF);
			add4("right", cx + 0.5 * u, cy - u / 2, u, u, KEY_RIGHT, false, 0xFFFFFF);

			// A (accept) / B (back)
			var d = u * 1.25;
			var ox = swap ? m : sw - m - 2.6 * u;
			var ax = ox + 1.35 * u;
			var ay = sh - m - d;
			var bx = ox;
			var by = ay - 0.75 * u;
			add4("accept", ax, ay, d, d, KEY_ENTER, true, 0x58D68D);
			add4("back", bx, by, d, d, KEY_ESCAPE, true, 0xE74C3C);

			placeLabel(labelA, ax + d / 2, ay + d / 2, d);
			placeLabel(labelB, bx + d / 2, by + d / 2, d);
		}
	}

	function placeLabel(t:TextField, cx:Float, cy:Float, size:Float):Void
	{
		var fmt = new TextFormat(null, Std.int(size * 0.5), 0xFFFFFF, true);
		t.defaultTextFormat = fmt;
		t.setTextFormat(fmt);
		t.x = cx - t.width / 2;
		t.y = cy - t.height / 2;
		t.visible = true;
	}

	// ---------------------------------------------------------------- drawing

	function redraw():Void
	{
		var g = graphics;
		g.clear();
		var a = TouchConfig.opacity;

		for (b in buttons)
		{
			var fillA = b.pressed ? Math.min(1, a + 0.35) : a * 0.45;
			g.lineStyle(3, b.color, Math.min(1, a + 0.25));
			g.beginFill(b.color, fillA);
			if (b.circle)
				g.drawCircle(b.x + b.w / 2, b.y + b.h / 2, b.w / 2);
			else
				g.drawRoundRect(b.x + 2, b.y + 2, b.w - 4, b.h - 4, b.w * 0.12, b.w * 0.12);
			g.endFill();
			g.lineStyle();

			glyph(g, b, Math.min(1, a + 0.3));
		}

		labelA.alpha = labelB.alpha = Math.min(1, a + 0.3);
	}

	function glyph(g:Graphics, b:Btn, alpha:Float):Void
	{
		var cx = b.x + b.w / 2;
		var cy = b.y + b.h / 2;

		switch (b.key)
		{
			case KEY_ENTER if (b.id == "pause"):
				var bw = b.w * 0.12;
				var bh = b.h * 0.42;
				g.beginFill(0xFFFFFF, alpha);
				g.drawRect(cx - bw * 1.6, cy - bh / 2, bw, bh);
				g.drawRect(cx + bw * 0.6, cy - bh / 2, bw, bh);
				g.endFill();
			case KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT:
				var s = Math.min(b.w, 220) * 0.22;
				// in hitbox mode the arrow sits in the lower part of the (tall) lane
				if (!b.circle && b.h > b.w * 1.4)
					cy = b.y + b.h - b.w * 0.5;
				g.beginFill(0xFFFFFF, alpha);
				switch (b.key)
				{
					case KEY_LEFT:
						tri(g, cx - s, cy, cx + s, cy - s * 1.1, cx + s, cy + s * 1.1);
					case KEY_RIGHT:
						tri(g, cx + s, cy, cx - s, cy - s * 1.1, cx - s, cy + s * 1.1);
					case KEY_UP:
						tri(g, cx, cy - s, cx - s * 1.1, cy + s, cx + s * 1.1, cy + s);
					default:
						tri(g, cx, cy + s, cx - s * 1.1, cy - s, cx + s * 1.1, cy - s);
				}
				g.endFill();
			default:
		}
	}

	static inline function tri(g:Graphics, x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float):Void
	{
		g.moveTo(x1, y1);
		g.lineTo(x2, y2);
		g.lineTo(x3, y3);
		g.lineTo(x1, y1);
	}
}
