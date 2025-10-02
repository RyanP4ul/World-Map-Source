package {
import flash.display.MovieClip;

public class Arrow extends MovieClip {

    public function Arrow() {
        addFrameScript(0, On, 2, Off, 4, Press);
    }

    private function On() : void {
        stop();
    }

    private function Off() : void {
        stop();
    }

    private function Press() : void {
        stop();
    }

}

}
