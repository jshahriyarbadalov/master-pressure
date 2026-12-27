package com.activedream.pipeads;

import android.app.Activity;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

/**
 * Ролик за награду (AdMob) и окно согласия (UMP) для Pipe Pressure. Больше ничего:
 * баннеров и межстраничной рекламы в игре нет.
 * Все вызовы SDK — в главном потоке Android, этого требует Google.
 */
public class PipeAds extends GodotPlugin {
	private static final String TAG = "PipeAds";

	private String unitId = "";
	private RewardedAd ad;
	private boolean loading;
	private boolean started;        // SDK запущен (после согласия)

	public PipeAds(Godot godot) {
		super(godot);
	}

	@NonNull
	@Override
	public String getPluginName() {
		return "PipeAds";
	}

	@NonNull
	@Override
	public Set<SignalInfo> getPluginSignals() {
		return new HashSet<>(Arrays.asList(
				new SignalInfo("consent_checked", Boolean.class, Boolean.class), // можно ли рекламу, нужна ли кнопка настроек
				new SignalInfo("ad_loaded"),
				new SignalInfo("ad_load_failed", Integer.class, String.class),
				new SignalInfo("ad_rewarded"),
				new SignalInfo("ad_closed"),
				new SignalInfo("ad_show_failed", String.class)));
	}

	/** Спросить согласие, если оно нужно в стране игрока, запустить SDK и загрузить первый ролик. */
	@UsedByGodot
	public void start(String rewardedUnitId) {
		unitId = rewardedUnitId;
		final Activity a = getActivity();
		if (a == null) {
			return;
		}
		a.runOnUiThread(() -> {
			ConsentInformation info = UserMessagingPlatform.getConsentInformation(a);
			info.requestConsentInfoUpdate(a, new ConsentRequestParameters.Builder().build(),
					() -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(a, err -> {
						if (err != null) {
							Log.w(TAG, "consent form: " + err.getMessage());
						}
						consentDone(a, info);
					}),
					err -> { // нет сети и т. п.: действует прошлое согласие
						Log.w(TAG, "consent update: " + err.getMessage());
						consentDone(a, info);
					});
		});
	}

	private void consentDone(Activity a, ConsentInformation info) {
		boolean can = info.canRequestAds();
		emitSignal("consent_checked", can, privacyRequired(info));
		if (!can) {
			return;
		}
		if (started) {
			loadOnUi(a);
			return;
		}
		started = true;
		// игра для 13+: рекламы для взрослых не показываем
		MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
				.setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_T).build());
		new Thread(() -> MobileAds.initialize(a, status -> a.runOnUiThread(() -> loadOnUi(a)))).start();
	}

	private static boolean privacyRequired(ConsentInformation info) {
		return info.getPrivacyOptionsRequirementStatus()
				== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
	}

	@UsedByGodot
	public void load() {
		final Activity a = getActivity();
		if (a != null) {
			a.runOnUiThread(() -> loadOnUi(a));
		}
	}

	private void loadOnUi(Activity a) {
		if (!started || loading) {
			return;
		}
		loading = true;
		ad = null;
		RewardedAd.load(a, unitId, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
			@Override
			public void onAdLoaded(@NonNull RewardedAd loaded) {
				loading = false;
				ad = loaded;
				emitSignal("ad_loaded");
			}

			@Override
			public void onAdFailedToLoad(@NonNull LoadAdError err) {
				loading = false;
				Log.w(TAG, "load: " + err.getCode() + " " + err.getMessage());
				emitSignal("ad_load_failed", err.getCode(), err.getMessage());
			}
		});
	}

	@UsedByGodot
	public void show() {
		final Activity a = getActivity();
		if (a == null) {
			emitSignal("ad_show_failed", "no activity");
			return;
		}
		a.runOnUiThread(() -> {
			final RewardedAd cur = ad;
			ad = null; // один ролик — один показ
			if (cur == null) {
				emitSignal("ad_show_failed", "not loaded");
				return;
			}
			cur.setFullScreenContentCallback(new FullScreenContentCallback() {
				@Override
				public void onAdDismissedFullScreenContent() {
					emitSignal("ad_closed");
				}

				@Override
				public void onAdFailedToShowFullScreenContent(@NonNull AdError err) {
					Log.w(TAG, "show: " + err.getMessage());
					emitSignal("ad_show_failed", err.getMessage());
				}
			});
			cur.show(a, item -> emitSignal("ad_rewarded"));
		});
	}

	/** Окно «Настройки конфиденциальности» Google: обязано быть доступно там, где его требует закон. */
	@UsedByGodot
	public void show_privacy_options() {
		final Activity a = getActivity();
		if (a == null) {
			return;
		}
		a.runOnUiThread(() -> UserMessagingPlatform.showPrivacyOptionsForm(a, err -> {
			if (err != null) {
				Log.w(TAG, "privacy options: " + err.getMessage());
			}
			consentDone(a, UserMessagingPlatform.getConsentInformation(a));
		}));
	}
}
