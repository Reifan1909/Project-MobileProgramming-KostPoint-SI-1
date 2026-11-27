package com.example.kostpoint;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.SurfaceTexture;
import android.location.Address;
import android.location.Geocoder;
import android.media.AudioAttributes;
import android.media.MediaMetadataRetriever;
import android.media.MediaPlayer;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.Surface;
import android.view.TextureView;
import android.view.View;
import android.widget.FrameLayout;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;

public class MainActivity extends FlutterActivity {
    private static final String LOCATION_CHANNEL = "com.example.kostpoint/location_search";
    private static final String MEDIA_CHANNEL = "com.example.kostpoint/media";
    private static final String VIDEO_VIEW_TYPE = "com.example.kostpoint/native_video_view";
    private final ExecutorService executor = Executors.newCachedThreadPool();
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        BinaryMessenger messenger = flutterEngine.getDartExecutor().getBinaryMessenger();
        new MethodChannel(messenger, LOCATION_CHANNEL)
                .setMethodCallHandler(this::onLocationMethodCall);
        new MethodChannel(messenger, MEDIA_CHANNEL)
                .setMethodCallHandler(this::onMediaMethodCall);
        flutterEngine
                .getPlatformViewsController()
                .getRegistry()
                .registerViewFactory(VIDEO_VIEW_TYPE, new NativeVideoViewFactory(messenger));
    }

    private void onLocationMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "getMapsApiKey":
                result.success(readMapsApiKey());
                break;
            case "geocodeIndonesia": {
                String query = call.argument("query");
                Integer maxResultsArg = call.argument("maxResults");
                int maxResults = maxResultsArg != null ? maxResultsArg : 8;
                if (query == null || query.trim().isEmpty()) {
                    result.success(new ArrayList<Map<String, Object>>());
                    return;
                }
                geocodeIndonesia(query.trim(), maxResults, result);
                break;
            }
            case "reverseGeocode": {
                Double lat = call.argument("latitude");
                Double lng = call.argument("longitude");
                if (lat == null || lng == null) {
                    result.success(null);
                    return;
                }
                reverseGeocode(lat, lng, result);
                break;
            }
            default:
                result.notImplemented();
                break;
        }
    }

    private void onMediaMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if ("getVideoThumbnail".equals(call.method)) {
            String path = call.argument("path");
            if (path == null || path.trim().isEmpty()) {
                result.success(null);
                return;
            }
            extractVideoThumbnail(path.trim(), result);
            return;
        }
        result.notImplemented();
    }

    private void extractVideoThumbnail(String path, MethodChannel.Result result) {
        executor.execute(() -> {
            MediaMetadataRetriever retriever = new MediaMetadataRetriever();
            try {
                if (path.startsWith("http://") || path.startsWith("https://")) {
                    retriever.setDataSource(path, new HashMap<>());
                } else {
                    retriever.setDataSource(path);
                }
                Bitmap frame = retriever.getFrameAtTime(
                        500_000L,
                        MediaMetadataRetriever.OPTION_CLOSEST_SYNC
                );
                if (frame == null) {
                    frame = retriever.getFrameAtTime(0L);
                }
                if (frame == null) {
                    mainHandler.post(() -> result.success(null));
                    return;
                }

                Bitmap scaled = scaleDownBitmap(frame, 720);
                ByteArrayOutputStream baos = new ByteArrayOutputStream();
                scaled.compress(Bitmap.CompressFormat.JPEG, 82, baos);
                byte[] bytes = baos.toByteArray();
                if (scaled != frame) {
                    scaled.recycle();
                }
                frame.recycle();
                mainHandler.post(() -> result.success(bytes));
            } catch (Exception e) {
                mainHandler.post(() -> result.success(null));
            } finally {
                try {
                    retriever.release();
                } catch (Exception ignored) {
                }
            }
        });
    }

    private Bitmap scaleDownBitmap(Bitmap src, int maxDim) {
        int w = src.getWidth();
        int h = src.getHeight();
        if (w <= maxDim && h <= maxDim) {
            return src;
        }
        float ratio = Math.min((float) maxDim / w, (float) maxDim / h);
        int targetW = Math.max(1, Math.round(w * ratio));
        int targetH = Math.max(1, Math.round(h * ratio));
        return Bitmap.createScaledBitmap(src, targetW, targetH, true);
    }

    private String readMapsApiKey() {
        try {
            ApplicationInfo appInfo = getPackageManager().getApplicationInfo(
                    getPackageName(),
                    PackageManager.GET_META_DATA
            );
            Bundle metaData = appInfo.metaData;
            if (metaData == null) {
                return null;
            }
            String key = metaData.getString("com.google.android.geo.API_KEY");
            if (key == null || key.trim().isEmpty() || "YOUR_GOOGLE_MAPS_API_KEY".equals(key)) {
                return null;
            }
            return key.trim();
        } catch (PackageManager.NameNotFoundException e) {
            return null;
        }
    }

    private void geocodeIndonesia(
            String query,
            int maxResults,
            MethodChannel.Result result
    ) {
        if (!Geocoder.isPresent()) {
            result.success(new ArrayList<Map<String, Object>>());
            return;
        }

        Geocoder geocoder = new Geocoder(this, new Locale("id", "ID"));
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocationName(
                    query,
                    maxResults,
                    -11.0,
                    95.0,
                    6.1,
                    141.0,
                    new Geocoder.GeocodeListener() {
                        @Override
                        public void onGeocode(@NonNull List<Address> addresses) {
                            List<Map<String, Object>> mapped = mapAddresses(addresses, query);
                            mainHandler.post(() -> result.success(mapped));
                        }

                        @Override
                        public void onError(String errorMessage) {
                            mainHandler.post(() -> result.success(new ArrayList<Map<String, Object>>()));
                        }
                    }
            );
            return;
        }

        executor.execute(() -> {
            try {
                @SuppressWarnings("deprecation")
                List<Address> addresses = geocoder.getFromLocationName(
                        query,
                        maxResults,
                        -11.0,
                        95.0,
                        6.1,
                        141.0
                );
                List<Map<String, Object>> mapped = mapAddresses(addresses, query);
                mainHandler.post(() -> result.success(mapped));
            } catch (IOException | IllegalArgumentException e) {
                mainHandler.post(() -> result.success(new ArrayList<Map<String, Object>>()));
            }
        });
    }

    private void reverseGeocode(double latitude, double longitude, MethodChannel.Result result) {
        if (!Geocoder.isPresent()) {
            result.success(null);
            return;
        }

        Geocoder geocoder = new Geocoder(this, new Locale("id", "ID"));
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocation(latitude, longitude, 1, new Geocoder.GeocodeListener() {
                @Override
                public void onGeocode(@NonNull List<Address> addresses) {
                    Map<String, Object> mapped = addresses.isEmpty()
                            ? null
                            : mapSingleAddress(addresses.get(0), null);
                    mainHandler.post(() -> result.success(mapped));
                }

                @Override
                public void onError(String errorMessage) {
                    mainHandler.post(() -> result.success(null));
                }
            });
            return;
        }

        executor.execute(() -> {
            try {
                @SuppressWarnings("deprecation")
                List<Address> addresses = geocoder.getFromLocation(latitude, longitude, 1);
                Map<String, Object> mapped = (addresses == null || addresses.isEmpty())
                        ? null
                        : mapSingleAddress(addresses.get(0), null);
                mainHandler.post(() -> result.success(mapped));
            } catch (IOException | IllegalArgumentException e) {
                mainHandler.post(() -> result.success(null));
            }
        });
    }

    private List<Map<String, Object>> mapAddresses(List<Address> addresses, String fallbackName) {
        List<Map<String, Object>> list = new ArrayList<>();
        if (addresses == null) {
            return list;
        }
        for (Address addr : addresses) {
            if (!isInIndonesia(addr.getLatitude(), addr.getLongitude())) {
                continue;
            }
            list.add(mapSingleAddress(addr, fallbackName));
        }
        return list;
    }

    private boolean isInIndonesia(double lat, double lng) {
        return lat >= -11.5 && lat <= 6.5 && lng >= 94.5 && lng <= 141.5;
    }

    private Map<String, Object> mapSingleAddress(Address addr, String fallbackName) {
        Map<String, Object> map = new HashMap<>();
        String feature = addr.getFeatureName();
        String thoroughfare = addr.getThoroughfare();
        String subLocality = addr.getSubLocality();
        String locality = addr.getLocality();
        String subAdmin = addr.getSubAdminArea();
        String admin = addr.getAdminArea();

        String addressLine = addr.getAddressLine(0);
        if (addressLine == null || addressLine.trim().isEmpty()) {
            StringBuilder sb = new StringBuilder();
            appendPart(sb, thoroughfare);
            appendPart(sb, subLocality);
            appendPart(sb, locality != null ? locality : subAdmin);
            addressLine = sb.toString();
        }

        String name = feature;
        if (name == null || name.trim().isEmpty() || name.matches("^[0-9A-Za-z+\\-]+$")) {
            name = (thoroughfare != null && !thoroughfare.trim().isEmpty())
                    ? thoroughfare
                    : (fallbackName != null ? fallbackName : "Titik Terpilih");
        }

        String city = subAdmin != null && !subAdmin.trim().isEmpty()
                ? subAdmin
                : (locality != null && !locality.trim().isEmpty()
                        ? locality
                        : (admin != null ? admin : "Indonesia"));

        map.put("name", name);
        map.put("address", addressLine);
        map.put("city", city);
        map.put("latitude", addr.getLatitude());
        map.put("longitude", addr.getLongitude());
        return map;
    }

    private void appendPart(StringBuilder sb, String part) {
        if (part != null && !part.trim().isEmpty()) {
            if (sb.length() > 0) {
                sb.append(", ");
            }
            sb.append(part.trim());
        }
    }

    @Override
    protected void onDestroy() {
        executor.shutdown();
        super.onDestroy();
    }

    private static class NativeVideoViewFactory extends PlatformViewFactory {
        private final BinaryMessenger messenger;

        NativeVideoViewFactory(BinaryMessenger messenger) {
            super(StandardMessageCodec.INSTANCE);
            this.messenger = messenger;
        }

        @NonNull
        @Override
        public PlatformView create(Context context, int viewId, @Nullable Object args) {
            String path = "";
            if (args instanceof Map) {
                Object rawPath = ((Map<?, ?>) args).get("path");
                if (rawPath != null) {
                    path = rawPath.toString().trim();
                }
            }
            return new NativeTextureVideoView(context, messenger, viewId, path);
        }
    }

    private static class NativeTextureVideoView
            implements PlatformView, TextureView.SurfaceTextureListener {
        private final Context context;
        private final MethodChannel viewChannel;
        private final FrameLayout container;
        private final TextureView textureView;
        private final String path;
        @Nullable private MediaPlayer mediaPlayer;
        @Nullable private Surface surface;
        private int videoWidth = 0;
        private int videoHeight = 0;
        private boolean isPrepared = false;
        private boolean isDisposed = false;

        NativeTextureVideoView(
                Context context,
                BinaryMessenger messenger,
                int viewId,
                String path
        ) {
            this.context = context;
            this.path = path;
            this.viewChannel = new MethodChannel(messenger, VIDEO_VIEW_TYPE + "_" + viewId);
            this.viewChannel.setMethodCallHandler(this::onViewCall);

            this.container = new FrameLayout(context);
            this.container.setBackgroundColor(Color.BLACK);

            this.textureView = new TextureView(context);
            this.textureView.setSurfaceTextureListener(this);
            FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    Gravity.CENTER
            );
            this.container.addView(this.textureView, params);
            this.container.addOnLayoutChangeListener((v, l, t, r, b, ol, ot, or, ob) ->
                    updateVideoAspectLayout());
        }

        private void onViewCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
            if (mediaPlayer == null || !isPrepared) {
                result.success(false);
                return;
            }
            switch (call.method) {
                case "play":
                    if (!mediaPlayer.isPlaying()) {
                        mediaPlayer.start();
                    }
                    result.success(true);
                    break;
                case "pause":
                    if (mediaPlayer.isPlaying()) {
                        mediaPlayer.pause();
                    }
                    result.success(false);
                    break;
                case "toggle":
                    if (mediaPlayer.isPlaying()) {
                        mediaPlayer.pause();
                        result.success(false);
                    } else {
                        mediaPlayer.start();
                        result.success(true);
                    }
                    break;
                default:
                    result.notImplemented();
                    break;
            }
        }

        @Override
        public void onSurfaceTextureAvailable(@NonNull SurfaceTexture st, int width, int height) {
            if (isDisposed || path.isEmpty()) {
                return;
            }
            startMediaPlayer(st);
        }

        @Override
        public void onSurfaceTextureSizeChanged(@NonNull SurfaceTexture st, int width, int height) {
            updateVideoAspectLayout();
        }

        @Override
        public boolean onSurfaceTextureDestroyed(@NonNull SurfaceTexture st) {
            releasePlayer();
            return true;
        }

        @Override
        public void onSurfaceTextureUpdated(@NonNull SurfaceTexture st) {
        }

        private void startMediaPlayer(SurfaceTexture surfaceTexture) {
            releasePlayer();
            try {
                surface = new Surface(surfaceTexture);
                MediaPlayer mp = new MediaPlayer();
                mp.setSurface(surface);
                mp.setAudioAttributes(
                        new AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_MEDIA)
                                .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE)
                                .build()
                );

                if (path.startsWith("http://") || path.startsWith("https://")) {
                    mp.setDataSource(context, Uri.parse(path));
                } else {
                    mp.setDataSource(path);
                }

                mp.setOnVideoSizeChangedListener((player, vw, vh) -> {
                    videoWidth = vw;
                    videoHeight = vh;
                    updateVideoAspectLayout();
                });

                mp.setOnPreparedListener(player -> {
                    if (isDisposed) {
                        return;
                    }
                    isPrepared = true;
                    player.start();
                    viewChannel.invokeMethod("onPrepared", null);
                });

                mp.setOnCompletionListener(player -> {
                    if (!isDisposed) {
                        viewChannel.invokeMethod("onCompleted", null);
                    }
                });

                mp.setOnErrorListener((player, what, extra) -> {
                    if (!isDisposed) {
                        viewChannel.invokeMethod("onError", null);
                    }
                    return true;
                });

                mediaPlayer = mp;
                mp.prepareAsync();
            } catch (Exception e) {
                if (!isDisposed) {
                    viewChannel.invokeMethod("onError", null);
                }
            }
        }

        private void updateVideoAspectLayout() {
            int cw = container.getWidth();
            int ch = container.getHeight();
            if (cw <= 0 || ch <= 0 || videoWidth <= 0 || videoHeight <= 0) {
                return;
            }
            float containerRatio = (float) cw / ch;
            float videoRatio = (float) videoWidth / videoHeight;
            int targetW = cw;
            int targetH = ch;
            if (videoRatio > containerRatio) {
                targetH = Math.round(cw / videoRatio);
            } else {
                targetW = Math.round(ch * videoRatio);
            }
            FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                    targetW,
                    targetH,
                    Gravity.CENTER
            );
            textureView.setLayoutParams(params);
        }

        private void releasePlayer() {
            isPrepared = false;
            if (mediaPlayer != null) {
                try {
                    if (mediaPlayer.isPlaying()) {
                        mediaPlayer.stop();
                    }
                } catch (IllegalStateException ignored) {
                }
                try {
                    mediaPlayer.release();
                } catch (Exception ignored) {
                }
                mediaPlayer = null;
            }
            if (surface != null) {
                surface.release();
                surface = null;
            }
        }

        @NonNull
        @Override
        public View getView() {
            return container;
        }

        @Override
        public void dispose() {
            isDisposed = true;
            viewChannel.setMethodCallHandler(null);
            releasePlayer();
        }
    }
}
