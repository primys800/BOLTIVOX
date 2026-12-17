package com.boltivox.google;

import android.content.Context;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Only a Firebase refresh credential and UID are persisted, encrypted with
 * an app-specific non-exportable Android Keystore key. Never backed up. */
final class SessionVault {
    private static final String ALIAS = "com.boltivox.game.firebase.session.v1";
    private static final byte[] AAD = "BOLTIVOX Firebase session v1".getBytes(StandardCharsets.UTF_8);
    private final AtomicFile file;
    SessionVault(Context context) {
        file = new AtomicFile(new File(context.getNoBackupFilesDir(), "firebase-session.v1"));
    }

    private SecretKey key(boolean create) throws Exception {
        KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
        ks.load(null);
        if (ks.containsAlias(ALIAS)) return (SecretKey) ks.getKey(ALIAS, null);
        if (!create) throw new IllegalStateException();
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(ALIAS,
                KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).build());
        return generator.generateKey();
    }

    synchronized boolean save(String json) {
        if (json == null || json.isEmpty() || json.length() > 16384) return false;
        FileOutputStream out = null;
        try {
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, key(true));
            cipher.updateAAD(AAD);
            byte[] iv = cipher.getIV();
            if (iv.length != 12) return false;
            byte[] ciphertext = cipher.doFinal(json.getBytes(StandardCharsets.UTF_8));
            byte[] record = ByteBuffer.allocate(1 + iv.length + ciphertext.length)
                .put((byte) 1).put(iv).put(ciphertext).array();
            out = file.startWrite();
            out.write(record);
            file.finishWrite(out);
            return true;
        } catch (Exception e) {
            if (out != null) file.failWrite(out);
            return false;
        }
    }

    synchronized String load() {
        try {
            if (!file.getBaseFile().exists()) return "";
            if (file.getBaseFile().length() > 65536) return "";
            byte[] record = file.readFully();
            if (record.length < 30 || record.length > 65536 || record[0] != 1) return "";
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, key(false), new GCMParameterSpec(128, record, 1, 12));
            cipher.updateAAD(AAD);
            return new String(cipher.doFinal(record, 13, record.length - 13), StandardCharsets.UTF_8);
        } catch (Exception e) { return ""; }
    }

    synchronized boolean clear() {
        file.delete();
        try {
            KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
            ks.load(null);
            ks.deleteEntry(ALIAS);
            return !file.getBaseFile().exists();
        } catch (Exception e) { return false; }
    }
}
