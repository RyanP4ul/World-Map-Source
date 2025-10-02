package {
import flash.display.*;
import flash.events.*;
import flash.geom.Rectangle;
import flash.text.TextField;

public dynamic class WorldMap extends MovieClip {

    private var game:MovieClip;
    public var mcMap:MovieClip, btnClose:SimpleButton;
    public var ArrowUp:MovieClip, ArrowLeft:MovieClip, ArrowRight:MovieClip, ArrowDown:MovieClip;
    public var ZoomOut:MovieClip, ZoomIn:MovieClip;
    public var BarUp:MovieClip, BarLeft:MovieClip, BarRight:MovieClip, BarDown:MovieClip;

    private var mapContainer:LoaderInfo;
    private var zoomMax:Number = 2.0, zoomMin:Number = 1.0, zoomScale:Number = 0.275, zoomRatio:Number = 0.75;
    private var mapSpd:Number = 20;
    private var clippingLeft:Number, clippingRight:Number, clippingTop:Number, clippingDown:Number;
    private var maxX:Number, maxY:Number, containerWidth:Number, containerHeight:Number;
    private var mapTrueWidth:Number, mapTrueHeight:Number;
    private var mapMoveDir:String;
    private var scrolling:Boolean = false;

    public function WorldMap() {
        addFrameScript(0, frame1, 1, frame2);
    }

    private function init():void {
        mapContainer = mcMap.loaderInfo;
        containerWidth = mapContainer.width;
        containerHeight = mapContainer.height;

        clippingLeft = BarUp.height;
        clippingTop = BarLeft.width;
        clippingDown = BarDown.y - BarDown.height;
        clippingRight = BarRight.x - BarRight.width;

        getMapMinAndMaxBoundaries();

        if (!mcMap.hasEventListener(MouseEvent.MOUSE_DOWN)) {
            mcMap.addEventListener(MouseEvent.MOUSE_DOWN, mouseDownHandler, false, 0, true);
            addEventListener(Event.REMOVED_FROM_STAGE, onMapRemove, false, 0, true);
        }

        btnClose.addEventListener(MouseEvent.CLICK, onClick, false, 0, true);
        addEventListener(Event.REMOVED_FROM_STAGE, onMapRemove, false, 0, true);
        addEventListener(MouseEvent.MOUSE_WHEEL, onMapMouseWheel, false, 0, true);

        ZoomOut.gotoAndStop("off");
        ZoomIn.addEventListener(MouseEvent.CLICK, zoomInHandler, false, 0, true);
        ZoomOut.addEventListener(MouseEvent.CLICK, zoomOutHandler, false, 0, true);

        for each (var arrow:MovieClip in [ArrowLeft, ArrowRight, ArrowUp, ArrowDown]) {
            arrow.addEventListener(MouseEvent.MOUSE_OVER, onArrowMovement);
        }

        mcMap.mcMapSizer.visible = false;
        zoomInHandler(null);
        setPlaces();
    }

    private function getMapMinAndMaxBoundaries():void {
        mapTrueWidth = mcMap.mcMapSizer.width * mcMap.scaleX;
        mapTrueHeight = mcMap.mcMapSizer.height * mcMap.scaleY;
        maxX = Math.round(-(mapTrueWidth - containerWidth));
        maxY = Math.round(-(mapTrueHeight - containerHeight));
    }

    private function mouseDownHandler(e:Event):void {
        var rect:Rectangle = new Rectangle(maxX, maxY, Math.abs(maxX), Math.abs(maxY));
        mcMap.startDrag(false, rect);

        if (!stage.hasEventListener(MouseEvent.MOUSE_UP)) {
            stage.addEventListener(MouseEvent.MOUSE_UP, mouseUpHandler, false, 0, true);
            stage.addEventListener(MouseEvent.MOUSE_MOVE, mouseMoveHandler, false, 0, true);
        }
    }

    private function mouseUpHandler(e:Event):void {
        mcMap.stopDrag();
        checkMapBoundaries();
        stage.removeEventListener(MouseEvent.MOUSE_UP, mouseUpHandler);
        stage.removeEventListener(MouseEvent.MOUSE_MOVE, mouseMoveHandler);
    }

    private function mouseMoveHandler(e:Event):void {
        if (!scrolling) scrolling = true;

        var rect:Rectangle = new Rectangle(clippingLeft, clippingTop, clippingRight, clippingDown);
        if (rect.contains(mouseX, mouseY)) {
            checkMapBoundaries();
        } else {
            mouseUpHandler(null);
        }
    }

    private function checkMapBoundaries():String {
        var arrowType:String = "None";

        var bounds:Array = [
            {cond: mcMap.y >= 0, axis: "y", value: 0, arrow: ArrowUp, label: "Down"},
            {cond: mcMap.y <= maxY, axis: "y", value: maxY, arrow: ArrowDown, label: "Up"},
            {cond: mcMap.x >= 0, axis: "x", value: 0, arrow: ArrowLeft, label: "Right"},
            {cond: mcMap.x <= maxX, axis: "x", value: maxX, arrow: ArrowRight, label: "Left"}
        ];

        for each (var b:Object in bounds) {
            if (b.cond) {
                mcMap[b.axis] = b.value;
                b.arrow.gotoAndStop("off");
                arrowType = b.label;
            } else if (b.arrow.currentLabel == "off") {
                b.arrow.gotoAndStop("on");
            }
        }

        return arrowType;
    }

    public function onMapRemove(e:Event):void {
        if (mcMap.hasEventListener(MouseEvent.MOUSE_DOWN)) mcMap.removeEventListener(MouseEvent.MOUSE_DOWN, mouseDownHandler);
        if (hasEventListener(MouseEvent.MOUSE_UP)) stage.removeEventListener(MouseEvent.MOUSE_UP, mouseUpHandler);
        stage.removeEventListener(Event.REMOVED_FROM_STAGE, onMapRemove);
    }

    private function onMapMouseWheel(e:MouseEvent):void {
        if (e.delta > 0 && zoomScale < zoomMax) Zoom(false);
        else if (e.delta < 0 && zoomScale > zoomMin) Zoom(true);
    }

    private function zoomInHandler(e:Event):void {
        if (zoomScale < zoomMax) Zoom(false);
    }

    private function zoomOutHandler(e:Event):void {
        if (zoomScale > zoomMin) Zoom(true);
    }

    private function Zoom(isZoom:Boolean):void {
        zoomScale += isZoom ? -zoomRatio : zoomRatio;

        ZoomOut.gotoAndStop(zoomScale <= zoomMin ? "off" : "on");
        ZoomIn.gotoAndStop(zoomScale >= zoomMax ? "off" : "on");

        ZoomOut.mouseEnabled = zoomScale > zoomMin;
        ZoomIn.mouseEnabled = zoomScale < zoomMax;

        for (var i:int = 0; i < mcMap.numChildren; i++) {
            var target:DisplayObject = mcMap.getChildAt(i);
            if (target is TextField) {
                var tf:TextField = TextField(target);
                if (tf.name.indexOf("Region_") != -1) tf.visible = zoomScale < 1.75;
                else if (tf.name.indexOf("Place_") != -1) tf.visible = zoomScale >= 1.75;
            }
        }

        var relX:Number = ((containerWidth / 2) + Math.abs(mcMap.x)) / mapTrueWidth;
        var relY:Number = ((containerHeight / 2) + Math.abs(mcMap.y)) / mapTrueHeight;

        mcMap.scaleX = mcMap.scaleY = zoomScale;
        getMapMinAndMaxBoundaries();

        var newX:Number = (containerWidth / 2) - (mapTrueWidth * relX);
        var newY:Number = (containerHeight / 2) - (mapTrueHeight * relY);

        if (isZoom) {
            newX = Math.max(Math.min(newX, 0), maxX);
            newY = Math.max(Math.min(newY, 0), maxY);
        }

        mcMap.x = newX;
        mcMap.y = newY;
        checkMapBoundaries();
    }

    private function onArrowMovement(e:Event):void {
        var arrow:MovieClip = MovieClip(e.currentTarget);
        mapMoveDir = arrow.name;
        arrow.gotoAndStop("press");
        arrow.addEventListener(MouseEvent.MOUSE_OUT, onOutOfArrow);
        addEventListener(Event.ENTER_FRAME, onMapMoveEnter);
    }

    private function onOutOfArrow(e:Event):void {
        var arrow:MovieClip = MovieClip(e.currentTarget);
        arrow.gotoAndStop("on");
        arrow.removeEventListener(MouseEvent.MOUSE_OUT, onOutOfArrow);
        removeEventListener(Event.ENTER_FRAME, onMapMoveEnter);
        mapMoveDir = "";
    }

    private function onMapMoveEnter(e:Event):void {
        switch (mapMoveDir) {
            case "ArrowRight": mcMap.x -= mapSpd; break;
            case "ArrowLeft":  mcMap.x += mapSpd; break;
            case "ArrowDown":  mcMap.y -= mapSpd; break;
            case "ArrowUp":    mcMap.y += mapSpd; break;
        }

        if (mapMoveDir.indexOf(checkMapBoundaries()) > -1) {
            this[mapMoveDir].removeEventListener(MouseEvent.MOUSE_OUT, onOutOfArrow);
            removeEventListener(Event.ENTER_FRAME, onMapMoveEnter);
            mapMoveDir = "";
        }
    }

    private function setPlaces():void {
        for (var i:int = 0; i < mcMap.numChildren; i++) {
            var target:DisplayObject = mcMap.getChildAt(i);
            if (target is MovieClip) {
                var tf:TextField = target as TextField;
                if (tf && tf.name.indexOf("B_") > -1) {
                    var btn:PlaceButton = new PlaceButton();
                    btn.x = tf.x + tf.width / 2;
                    btn.y = tf.y + 13;
                    mcMap.addChild(btn);
                }
            }
        }
    }

    private function onClick(e:MouseEvent):void {
        mcMap.removeEventListener(MouseEvent.MOUSE_DOWN, mouseDownHandler);
        removeEventListener(Event.REMOVED_FROM_STAGE, onMapRemove);
        removeEventListener(MouseEvent.MOUSE_WHEEL, onMapMouseWheel);
        ZoomIn.removeEventListener(MouseEvent.CLICK, zoomInHandler);
        ZoomOut.removeEventListener(MouseEvent.CLICK, zoomOutHandler);

        for each (var arrow:MovieClip in [ArrowLeft, ArrowRight, ArrowUp, ArrowDown]) {
            arrow.removeEventListener(MouseEvent.MOUSE_OVER, onArrowMovement);
        }

        if (game.ui.mcPopup.currentLabel == "Map") game.ui.mcPopup.onClose();
        parent.removeChild(this);
    }

    private function frame1():void {
        game = MovieClip(stage.getChildAt(0));
    }

    private function frame2():void {
        init();
        stop();
    }
}
}
