import Toybox.Application.Storage;
import Toybox.Lang;

// "run":    [id, category, start]           the running block, or null
// "blocks": [[id, category, start, end, sent], ...]
// "mru":    category names, most recent first
// "runSent": id of the running block the server last confirmed, "" for idle
// "cats":   category list from the server
// Times are UTC epoch seconds.
(:background)
module Store {
    function running() as Array? {
        return Storage.getValue("run") as Array?;
    }

    function blocks() as Array {
        var b = Storage.getValue("blocks");
        return b == null ? [] : b as Array;
    }

    function begin(cat as String, t as Number) as Void {
        var seq = Storage.getValue("seq");
        seq = seq == null ? 1 : (seq as Number) + 1;
        Storage.setValue("seq", seq);
        Storage.setValue("run", [t.format("%d") + "-" + seq.format("%d"), cat, t]);
        touch(cat);
    }

    function stop(t as Number) as Void {
        var run = running() as Array;
        var b = blocks();
        b.add([run[0], run[1], run[2], t, false]);
        Storage.setValue("blocks", b);
        Storage.deleteValue("run");
    }

    function switchTo(cat as String, t as Number) as Void {
        stop(t);
        begin(cat, t);
    }

    function discard() as Void {
        Storage.deleteValue("run");
    }

    function touch(cat as String) as Void {
        var mru = Storage.getValue("mru");
        mru = mru == null ? [] : mru as Array;
        mru.remove(cat);
        Storage.setValue("mru", [cat].addAll(mru));
    }

    function runKey() as String {
        var run = running();
        return run == null ? "" : run[0] as String;
    }

    function unsent(max as Number) as Array {
        var out = [];
        var b = blocks();
        for (var i = 0; i < b.size() && out.size() < max; i++) {
            if (!(b[i] as Array)[4]) {
                out.add(b[i]);
            }
        }
        return out;
    }

    function needsSync() as Boolean {
        return unsent(1).size() > 0 || !runKey().equals(Storage.getValue("runSent"));
    }

    // Marks confirmed ids as sent and keeps only today's sent blocks. Unsent blocks are never removed.
    function confirm(ids as Array, sentRun as String, t as Number) as Void {
        var cut = Day.start(t);
        var keep = [];
        var b = blocks();
        for (var i = 0; i < b.size(); i++) {
            var k = b[i] as Array;
            if (ids.indexOf(k[0]) >= 0) {
                k[4] = true;
            }
            if (!k[4] || k[3] >= cut) {
                keep.add(k);
            }
        }
        Storage.setValue("blocks", keep);
        Storage.setValue("runSent", sentRun);
    }

    function list() as Array {
        var c = Storage.getValue("cats");
        return c == null ? Categories.LIST : c as Array;
    }

    function setCategories(cats as Array) as Void {
        Storage.setValue("cats", cats);
    }

    function categories() as Array {
        var all = list();
        var out = [];
        var mru = Storage.getValue("mru") as Array?;
        if (mru != null) {
            for (var i = 0; i < mru.size(); i++) {
                if (all.indexOf(mru[i]) >= 0) {
                    out.add(mru[i]);
                }
            }
        }
        for (var i = 0; i < all.size(); i++) {
            if (out.indexOf(all[i]) < 0) {
                out.add(all[i]);
            }
        }
        return out;
    }

    // Seconds per category inside the local day containing t, running block included.
    function totals(t as Number) as Dictionary {
        var from = Day.start(t);
        var to = Day.next(from);
        var out = {};
        var b = blocks();
        for (var i = 0; i < b.size(); i++) {
            var k = b[i] as Array;
            add(out, k[1], Day.overlap(k[2], k[3], from, to));
        }
        var run = running();
        if (run != null) {
            add(out, run[1], Day.overlap(run[2], t, from, to));
        }
        return out;
    }

    function add(out as Dictionary, cat as String, secs as Number) as Void {
        if (secs > 0) {
            out[cat] = out.hasKey(cat) ? (out[cat] as Number) + secs : secs;
        }
    }
}
