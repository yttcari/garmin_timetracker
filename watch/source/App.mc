import Toybox.Application;
import Toybox.Background;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class App extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    // Only called for the foreground app; onStart also runs in the background process.
    function getInitialView() {
        if (Background.getTemporalEventRegisteredTime() == null) {
            Background.registerForTemporalEvent(new Time.Duration(5 * 60));
        }
        new Sync(null, true).start();
        return [new MainView(), new MainDelegate()];
    }

    function getServiceDelegate() {
        return [new SyncService()];
    }
}
