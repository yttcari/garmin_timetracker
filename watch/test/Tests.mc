import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;

(:test)
function dayStartIsLocalMidnight(logger as Logger) as Boolean {
    var t = Day.now();
    var s = Day.start(t);
    var i = Gregorian.info(new Time.Moment(s), Time.FORMAT_SHORT);
    logger.debug("now=" + t + " midnight=" + s);
    return s <= t && t - s < 86400 && i.hour == 0 && i.min == 0 && i.sec == 0 && Day.next(s) - s == 86400;
}

(:test)
function blockCrossingMidnightIsSplit(logger as Logger) as Boolean {
    Storage.clearValues();
    var m = Day.start(Day.now());
    Store.begin("Work", m - 600);
    Store.stop(m + 900);
    var before = Store.totals(m - 1)["Work"];
    var after = Store.totals(m + 1000)["Work"];
    logger.debug("before=" + before + " after=" + after);
    return before == 600 && after == 900;
}

(:test)
function runningBlockCrossingMidnight(logger as Logger) as Boolean {
    Storage.clearValues();
    var m = Day.start(Day.now());
    Store.begin("Study", m - 300);
    return Store.totals(m + 120)["Study"] == 120 && Store.totals(m - 1)["Study"] == 299;
}

(:test)
function switchUsesSameSecond(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Work", 1000);
    Store.switchTo("Meal", 1500);
    var b = Store.blocks()[0] as Array;
    var run = Store.running() as Array;
    return b[1].equals("Work") && b[3] == 1500 && run[1].equals("Meal") && run[2] == 1500 && !b[0].equals(run[0]);
}

(:test)
function discardSavesNothing(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Break", 1000);
    Store.discard();
    return Store.running() == null && Store.blocks().size() == 0;
}

(:test)
function mostRecentCategoryFirst(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Meal", 1000);
    Store.switchTo("Study", 1100);
    var c = Store.categories();
    logger.debug(c.toString());
    return c[0].equals("Study") && c[1].equals("Meal") && c.size() == Categories.LIST.size();
}
