import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

// Sends unsent blocks in batches plus the running block. Stops after ~20 s,
// because the system kills a background run after 30 s.
(:background)
class Sync {
    var done as Method?;
    var started as Number = 0;
    var sentRun as String = "";
    var force as Boolean;

    // force: send once even with nothing queued, to fetch the category list.
    function initialize(callback as Method?, forceOnce as Boolean) {
        done = callback;
        force = forceOnce;
    }

    function start() as Void {
        started = Day.now();
        next();
    }

    function next() as Void {
        if ((!force && !Store.needsSync()) || Day.now() - started > 20) {
            finish();
            return;
        }
        force = false;
        var blocks = [];
        var b = Store.unsent(10);
        for (var i = 0; i < b.size(); i++) {
            var k = b[i] as Array;
            blocks.add({"id" => k[0], "cat" => k[1], "start" => k[2], "end" => k[3]});
        }
        var run = Store.running();
        sentRun = Store.runKey();
        var body = {
            "at" => Day.now(),
            "blocks" => blocks,
            "running" => run == null ? null : {"id" => run[0], "cat" => run[1], "start" => run[2]}
        };
        Communications.makeWebRequest(Secrets.URL + "/watch/sync", body, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON,
                "Authorization" => "Bearer " + Secrets.TOKEN
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onResponse));
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        if (code != 200) {
            finish();
            return;
        }
        var d = data as Dictionary;
        Store.confirm(d["ok"] as Array, sentRun, Day.now());
        Store.setCategories(d["cats"] as Array);
        next();
    }

    function finish() as Void {
        if (done != null) {
            done.invoke();
        }
    }
}

(:background)
class SyncService extends System.ServiceDelegate {
    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        new Sync(method(:exit), false).start();
    }

    function exit() as Void {
        Background.exit(null);
    }
}
