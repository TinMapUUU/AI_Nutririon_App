/**
 * Interstitial Ad Session and State Machine
 * 
 * Manages the full lifecycle of presenting an interstitial ad:
 * - Safety timeout (resolves false if ad does not open within timeoutMs)
 * - Immediate resolution on background / inactive AppState transition
 * - Single-flight re-entrancy protection (rejects concurrent show requests)
 * - Clean teardown and rejection on unmount
 * - Preloading next ad on close
 */

export interface InterstitialAdLike {
  addAdEventListener: (eventType: string, listener: (arg?: any) => void) => () => void;
  load: () => void;
  show: () => Promise<void> | void;
}

export interface InterstitialSessionOptions {
  ad: InterstitialAdLike;
  timeoutMs?: number;
  onLoaded?: () => void;
  onImpression?: () => void | Promise<void>;
  onPreload?: () => void;
}

export class InterstitialAdSession {
  private ad: InterstitialAdLike;
  private timeoutMs: number;
  private onLoaded?: () => void;
  private onImpression?: () => void | Promise<void>;
  private onPreload?: () => void;

  private isShowing = false;
  private hasOpened = false;
  private isLoadedState = false;
  private resolvePromise: ((shown: boolean) => void) | null = null;
  private timeoutTimer: any = null;
  private unsubs: Array<() => void> = [];

  constructor(options: InterstitialSessionOptions) {
    this.ad = options.ad;
    this.timeoutMs = options.timeoutMs ?? 5000;
    this.onLoaded = options.onLoaded;
    this.onImpression = options.onImpression;
    this.onPreload = options.onPreload;
    this.setupListeners();
  }

  private setupListeners() {
    const unsubLoaded = this.ad.addAdEventListener("loaded", () => {
      this.isLoadedState = true;
      if (this.onLoaded) {
        try {
          this.onLoaded();
        } catch {}
      }
    });

    const unsubOpened = this.ad.addAdEventListener("opened", () => {
      this.hasOpened = true;
      this.clearTimeoutTimer();
      if (this.onImpression) {
        try {
          void this.onImpression();
        } catch {}
      }
    });

    const unsubClosed = this.ad.addAdEventListener("closed", () => {
      this.isLoadedState = false;
      if (this.onPreload) {
        try {
          this.onPreload();
        } catch {}
      } else {
        try {
          this.ad.load();
        } catch {}
      }
      this.finish(true);
    });

    const unsubError = this.ad.addAdEventListener("error", (_err) => {
      this.isLoadedState = false;
      this.finish(false);
    });

    this.unsubs = [unsubLoaded, unsubOpened, unsubClosed, unsubError];
  }

  private clearTimeoutTimer() {
    if (this.timeoutTimer) {
      clearTimeout(this.timeoutTimer);
      this.timeoutTimer = null;
    }
  }

  private finish(shown: boolean) {
    this.clearTimeoutTimer();
    this.isShowing = false;
    this.hasOpened = false;
    if (this.resolvePromise) {
      const resolve = this.resolvePromise;
      this.resolvePromise = null;
      resolve(shown);
    }
  }

  public getIsShowing(): boolean {
    return this.isShowing;
  }

  public getIsLoaded(): boolean {
    return this.isLoadedState;
  }

  public setIsLoadedForTesting(loaded: boolean): void {
    this.isLoadedState = loaded;
  }

  public getHasOpened(): boolean {
    return this.hasOpened;
  }

  public handleAppStateChange(nextState: string) {
    if (nextState === "background" || nextState === "inactive") {
      if (this.isShowing && !this.hasOpened) {
        this.finish(false);
      }
    }
  }

  public async showAd(): Promise<boolean> {
    // Re-entrancy guard: if already showing or waiting, return false immediately
    if (this.isShowing) {
      return false;
    }

    if (!this.isLoadedState) {
      return false;
    }

    return new Promise<boolean>((resolve) => {
      this.resolvePromise = resolve;
      this.isShowing = true;
      this.hasOpened = false;

      // Timeout safety: if ad does not fire OPENED before timeoutMs, resolve false
      this.timeoutTimer = setTimeout(() => {
        this.finish(false);
      }, this.timeoutMs);

      try {
        const showResult = this.ad.show();
        if (showResult && typeof (showResult as any).catch === "function") {
          (showResult as any).catch(() => {
            this.finish(false);
          });
        }
      } catch {
        this.finish(false);
      }
    });
  }

  public destroy() {
    for (const unsub of this.unsubs) {
      try {
        unsub();
      } catch {}
    }
    this.unsubs = [];
    this.finish(false);
  }
}
