import Toybox.Lang;
import Toybox.WatchUi;

module Menus {
    function categories() as Menu2 {
        var m = new WatchUi.Menu2({:title => "Category"});
        var list = Store.categories();
        for (var i = 0; i < list.size(); i++) {
            m.addItem(new WatchUi.MenuItem(list[i], null, list[i], null));
        }
        return m;
    }

    function actions() as Menu2 {
        var m = new WatchUi.Menu2({:title => (Store.running() as Array)[1]});
        m.addItem(new WatchUi.MenuItem("Switch", null, :switch, null));
        m.addItem(new WatchUi.MenuItem("Stop and save", null, :stop, null));
        m.addItem(new WatchUi.MenuItem("Discard", null, :discard, null));
        return m;
    }

    function totals() as Menu2 {
        var m = new WatchUi.Menu2({:title => "Today"});
        var t = Store.totals(Day.now());
        var cats = t.keys();
        for (var i = 1; i < cats.size(); i++) {
            for (var j = i; j > 0 && t[cats[j]] > t[cats[j - 1]]; j--) {
                var k = cats[j];
                cats[j] = cats[j - 1];
                cats[j - 1] = k;
            }
        }
        for (var i = 0; i < cats.size(); i++) {
            m.addItem(new WatchUi.MenuItem(cats[i], Day.hm(t[cats[i]]), i, null));
        }
        if (cats.size() == 0) {
            m.addItem(new WatchUi.MenuItem("Nothing yet", null, 0, null));
        }
        return m;
    }
}

class CategoryDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var cat = item.getId() as String;
        if (Store.running() == null) {
            Store.begin(cat, Day.now());
        } else {
            Store.switchTo(cat, Day.now());
        }
        new Sync(null, false).start();
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}

class ActionDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :switch) {
            WatchUi.switchToView(Menus.categories(), new CategoryDelegate(), WatchUi.SLIDE_LEFT);
        } else if (id == :stop) {
            Store.stop(Day.now());
            new Sync(null, false).start();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else {
            WatchUi.switchToView(new WatchUi.Confirmation("Discard this block?"), new DiscardDelegate(), WatchUi.SLIDE_LEFT);
        }
    }
}

class DiscardDelegate extends WatchUi.ConfirmationDelegate {
    function initialize() {
        ConfirmationDelegate.initialize();
    }

    function onResponse(response as Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            Store.discard();
            new Sync(null, false).start();
        }
        return true;
    }
}
