import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class MainView extends WatchUi.View {
    var timer as Timer.Timer;

    function initialize() {
        View.initialize();
        timer = new Timer.Timer();
    }

    function onShow() as Void {
        timer.start(method(:tick), 1000, true);
    }

    function onHide() as Void {
        timer.stop();
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var x = dc.getWidth() / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var run = Store.running();
        if (run == null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, 100, Graphics.FONT_MEDIUM, "Idle", c);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, 150, Graphics.FONT_TINY, "START to begin", c);
            return;
        }
        var now = Day.now();
        var cat = run[1] as String;
        var today = Store.totals(now)[cat];
        dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 60, Graphics.FONT_MEDIUM, cat, c);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 120, Graphics.FONT_NUMBER_MEDIUM, Day.clock(now - (run[2] as Number)), c);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 180, Graphics.FONT_SMALL, "Today " + Day.hm(today == null ? 0 : today as Number), c);
    }
}
