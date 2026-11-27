package com.example.kostpoint;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.location.Address;
import android.location.Geocoder;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.MediaController;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.VideoView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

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
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "com.example.kostpoint/location_search";
    private static final String VIDEO_VIEW_TYPE = "com.example.kostpoint/native_video_view";
    private final ExecutorService executor = Executors.newCachedThreadPool();
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler(this::onMethodCall);
        flutterEngine
                .getPlatformViewsController()
                .getRegistry()
                .registerViewFactory(VIDEO_VIEW_TYPE, new NativeVideoViewFactory());
    }

    private void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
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
        NativeVideoViewFactory() {
            super(StandardMessageCodec.INSTANCE);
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
            return new NativeVideoPlatformView(context, path);
        }
    }

    private static class NativeVideoPlatformView implements PlatformView {
        private final FrameLayout container;
        private final VideoView videoView;

        NativeVideoPlatformView(Context context, String path) {
            container = new FrameLayout(context);
            container.setBackgroundColor(Color.BLACK);

            videoView = new VideoView(context);
            FrameLayout.LayoutParams videoParams = new FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    Gravity.CENTER
            );
            container.addView(videoView, videoParams);

            ProgressBar spinner = new ProgressBar(context);
            FrameLayout.LayoutParams spinnerParams = new FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    Gravity.CENTER
            );
            container.addView(spinner, spinnerParams);

            MediaController controller = new MediaController(context);
            controller.setAnchorView(videoView);
            videoView.setMediaController(controller);

            videoView.setOnPreparedListener(mp -> {
                spinner.setVisibility(View.GONE);
                mp.setLooping(false);
                videoView.start();
            });

            videoView.setOnErrorListener((mp, what, extra) -> {
                spinner.setVisibility(View.GONE);
                TextView errorText = new TextView(context);
                errorText.setText("Video tidak dapat diputar.");
                errorText.setTextColor(Color.WHITE);
                errorText.setGravity(Gravity.CENTER);
                container.addView(errorText, spinnerParams);
                return true;
            });

            if (path.startsWith("http://") || path.startsWith("https://")) {
                videoView.setVideoURI(Uri.parse(path));
            } else if (!path.isEmpty()) {
                videoView.setVideoPath(path);
            } else {
                spinner.setVisibility(View.GONE);
            }
        }

        @NonNull
        @Override
        public View getView() {
            return container;
        }

        @Override
        public void dispose() {
            videoView.stopPlayback();
        }
    }
}
