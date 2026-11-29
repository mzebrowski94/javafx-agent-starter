package dev.projectf.viewmodel;

import java.util.concurrent.Executor;

/// Runs a task on the UI thread. A ViewModel receives every asynchronous result through it.
public interface UiThread extends Executor {}
