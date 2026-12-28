import Toybox.Application.Storage;
import Toybox.Lang;

// "run":    [id, category, start]           the running block, or null
// "blocks": [[id, category, start, end, sent], ...]
// "mru":    category names, most recent first
// Times are UTC epoch seconds.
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

    function categories() as Array {
        var out = [];
        var mru = Storage.getValue("mru") as Array?;
        if (mru != null) {
            for (var i = 0; i < mru.size(); i++) {
                if (Categories.LIST.indexOf(mru[i]) >= 0) {
                    out.add(mru[i]);
                }
            }
        }
        for (var i = 0; i < Categories.LIST.size(); i++) {
            if (out.indexOf(Categories.LIST[i]) < 0) {
                out.add(Categories.LIST[i]);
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
