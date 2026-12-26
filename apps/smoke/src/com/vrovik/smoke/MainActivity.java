package com.vrovik.smoke;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.WebView;

/** أبسط غلاف WebView — الهدف منه إن الـpipeline يبني ويوقّع، مش إنه لعبة. */
public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        WebView w = new WebView(this);
        w.getSettings().setJavaScriptEnabled(true);
        w.loadUrl("file:///android_asset/index.html");
        setContentView(w);
    }
}
