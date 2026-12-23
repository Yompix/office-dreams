package com.yompix.echo;

import android.content.*;

public final class Boot extends BroadcastReceiver { @Override public void onReceive(Context c, Intent i) { if (App.me.engine != null && App.me.engine.ready()) Node.start(c); } }
