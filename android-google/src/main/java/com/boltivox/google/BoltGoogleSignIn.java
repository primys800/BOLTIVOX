package com.boltivox.google;

import android.app.Activity;
import android.os.CancellationSignal;
import androidx.annotation.NonNull;
import androidx.credentials.Credential;
import androidx.credentials.CustomCredential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.GetCredentialException;
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;

/** Native account selection and encrypted Firebase session persistence. Never logs credentials. */
public final class BoltGoogleSignIn extends GodotPlugin {
    private int generation = 0;
    private CancellationSignal cancellation;
    private String result = "";
    private boolean running = false;
    private SessionVault vault;

    private synchronized SessionVault sessionVault() {
        Activity activity = getActivity();
        if (vault == null && activity != null) vault = new SessionVault(activity.getApplicationContext());
        return vault;
    }

    @UsedByGodot public boolean saveSession(String json) {
        SessionVault v = sessionVault();
        return v != null && v.save(json);
    }

    @UsedByGodot public String loadSession() {
        SessionVault v = sessionVault();
        return v == null ? "" : v.load();
    }

    @UsedByGodot public boolean clearSession() {
        SessionVault v = sessionVault();
        return v != null && v.clear();
    }

    public BoltGoogleSignIn(Godot godot) { super(godot); }
    @NonNull @Override public String getPluginName() { return "BoltGoogleSignIn"; }

    @UsedByGodot public synchronized boolean beginSignIn(String webClientId) {
        if (running || webClientId == null || !webClientId.endsWith(".apps.googleusercontent.com")) return false;
        Activity activity = getActivity();
        if (activity == null || activity.isFinishing()) return false;
        final int epoch = ++generation;
        final CancellationSignal signal = new CancellationSignal();
        cancellation = signal;
        result = "";
        running = true;
        activity.runOnUiThread(() -> {
            try {
                GetSignInWithGoogleOption option = new GetSignInWithGoogleOption.Builder(webClientId).build();
                GetCredentialRequest request = new GetCredentialRequest.Builder().addCredentialOption(option).build();
                CredentialManager.create(activity).getCredentialAsync(activity, request, signal,
                    activity.getMainExecutor(), new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                    @Override public void onResult(GetCredentialResponse response) {
                        try {
                            Credential credential = response.getCredential();
                            if (!(credential instanceof CustomCredential) ||
                                !GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(credential.getType())) {
                                finish(epoch, false, "", "UNSUPPORTED CREDENTIAL"); return;
                            }
                            String token = GoogleIdTokenCredential.createFrom(credential.getData()).getIdToken();
                            finish(epoch, !token.isEmpty(), token, "SIGN-IN FAILED");
                        } catch (Exception e) { finish(epoch, false, "", "SIGN-IN FAILED"); }
                    }
                    @Override public void onError(@NonNull GetCredentialException error) {
                        finish(epoch, false, "", "SIGN-IN CANCELLED OR FAILED");
                    }
                });
            } catch (Exception e) { finish(epoch, false, "", "SIGN-IN FAILED"); }
        });
        return true;
    }

    private synchronized void finish(int epoch, boolean ok, String token, String message) {
        if (epoch != generation || !running) return;
        running = false;
        cancellation = null;
        try {
            JSONObject response = new JSONObject();
            response.put("ok", ok);
            if (ok) response.put("token", token);
            else response.put("message", message);
            result = response.toString();
        } catch (Exception e) { result = "{\"ok\":false}"; }
    }

    @UsedByGodot public synchronized String takeResult() {
        String value = result;
        result = "";
        return value;
    }

    @UsedByGodot public void cancelSignIn() {
        CancellationSignal signal;
        synchronized (this) {
            generation++;
            running = false;
            result = "";
            signal = cancellation;
            cancellation = null;
        }
        if (signal != null) signal.cancel();
    }
}
