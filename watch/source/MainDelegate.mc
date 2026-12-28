import Toybox.Lang;
import Toybox.WatchUi;

class MainDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (Store.running() == null) {
            WatchUi.pushView(Menus.categories(), new CategoryDelegate(), WatchUi.SLIDE_UP);
        } else {
            WatchUi.pushView(Menus.actions(), new ActionDelegate(), WatchUi.SLIDE_UP);
        }
        return true;
    }

    function onNextPage() as Boolean {
        return showTotals();
    }

    function onPreviousPage() as Boolean {
        return showTotals();
    }

    function showTotals() as Boolean {
        WatchUi.pushView(Menus.totals(), new WatchUi.Menu2InputDelegate(), WatchUi.SLIDE_UP);
        return true;
    }
}
