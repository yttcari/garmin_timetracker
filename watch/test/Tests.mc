import Toybox.Application.Storage;
import Toybox.Communications;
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

(:test)
function confirmKeepsUnsentAndTodaysSent(logger as Logger) as Boolean {
    Storage.clearValues();
    var m = Day.start(Day.now());
    Store.begin("Work", m - 7200);
    Store.switchTo("Meal", m - 3600);
    Store.switchTo("Study", m + 60);
    Store.stop(m + 120);
    var b = Store.blocks();
    var oldSent = (b[0] as Array)[0];
    var todaySent = (b[2] as Array)[0];
    Store.confirm([oldSent, todaySent, "unknown-id"], "", m + 200);
    var left = Store.blocks();
    logger.debug(left.toString());
    return left.size() == 2 && (left[0] as Array)[1].equals("Meal") && !(left[0] as Array)[4]
        && (left[1] as Array)[0].equals(todaySent) && (left[1] as Array)[4]
        && Store.unsent(10).size() == 1;
}

(:test)
function duplicateConfirmIsHarmless(logger as Logger) as Boolean {
    Storage.clearValues();
    var t = Day.now();
    Store.begin("Work", t - 100);
    Store.stop(t);
    var id = (Store.blocks()[0] as Array)[0];
    Store.confirm([id], "", t);
    Store.confirm([id], "", t);
    return Store.blocks().size() == 1 && Store.unsent(10).size() == 0;
}

(:test)
function runningBlockNeedsSyncUntilConfirmed(logger as Logger) as Boolean {
    Storage.clearValues();
    var a = Store.needsSync();
    Store.confirm([], "", Day.now());
    var b = Store.needsSync();
    Store.begin("Work", Day.now());
    var c = Store.needsSync();
    Store.confirm([], Store.runKey(), Day.now());
    var d = Store.needsSync();
    return a && !b && c && !d;
}

(:test)
function phoneOutOfRangeKeepsQueue(logger as Logger) as Boolean {
    Storage.clearValues();
    var t = Day.now();
    Store.begin("Work", t - 100);
    Store.stop(t);
    new Sync(null, false).onResponse(Communications.BLE_CONNECTION_UNAVAILABLE, null);
    return Store.unsent(10).size() == 1 && Store.needsSync();
}

(:test)
function batchesAreTen(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Work", 1000);
    for (var i = 1; i <= 25; i++) {
        Store.switchTo("Work", 1000 + i);
    }
    return Store.unsent(10).size() == 10 && Store.unsent(100).size() == 25;
}

(:test)
function confirmMatchesIdsFromJson(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Work", 1000);
    Store.stop(1100);
    var id = (Store.blocks()[0] as Array)[0] as String;
    var fresh = id.substring(0, 2) + id.substring(2, id.length());
    Store.confirm([fresh], "", 1100);
    return Store.unsent(10).size() == 0;
}

(:test)
function serverCategoriesReplaceConfig(logger as Logger) as Boolean {
    Storage.clearValues();
    Store.begin("Meal", 1000);
    Store.switchTo("Break", 1100);
    Store.setCategories(["Work", "Gym", "Meal"]);
    var c = Store.categories();
    logger.debug(c.toString());
    return c.size() == 3 && c[0].equals("Meal") && c[1].equals("Work") && c[2].equals("Gym");
}

(:test)
function syncReplyUpdatesCategories(logger as Logger) as Boolean {
    Storage.clearValues();
    new Sync(null, true).onResponse(200, {"ok" => [], "cats" => ["Work", "Gym"]});
    var c = Store.categories();
    return c.size() == 2 && c[0].equals("Work") && c[1].equals("Gym") && !Store.needsSync();
}
