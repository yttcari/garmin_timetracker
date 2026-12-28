import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

(:background)
module Day {
    function now() as Number {
        return Time.now().value();
    }

    // Local midnight at or before epoch t.
    function start(t as Number) as Number {
        var i = Gregorian.info(new Time.Moment(t), Time.FORMAT_SHORT);
        return t - (i.hour as Number) * 3600 - (i.min as Number) * 60 - (i.sec as Number);
    }

    // Next local midnight; jumping 36h handles 23h and 25h DST days.
    function next(dayStart as Number) as Number {
        return start(dayStart + 36 * 3600);
    }

    function overlap(s as Number, e as Number, from as Number, to as Number) as Number {
        var d = (e < to ? e : to) - (s > from ? s : from);
        return d > 0 ? d : 0;
    }

    function clock(secs as Number) as String {
        return (secs / 3600).format("%d") + ":" + (secs / 60 % 60).format("%02d") + ":" + (secs % 60).format("%02d");
    }

    function hm(secs as Number) as String {
        return (secs / 3600).format("%d") + "h " + (secs / 60 % 60).format("%02d") + "m";
    }
}
