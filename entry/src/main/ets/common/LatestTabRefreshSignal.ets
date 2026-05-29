/**
 * Cross-tab signal: increment to request a manual refresh of Latest / Updates content.
 * @see TachiyomiSY HomeScreen — tab onReselect when already selected
 */
export class LatestTabRefreshSignal {
  static readonly NONCE_KEY: string = 'latestTabRefreshNonce';

  static requestRefresh(): void {
    const current = AppStorage.get<number>(LatestTabRefreshSignal.NONCE_KEY) ?? 0;
    AppStorage.setOrCreate(LatestTabRefreshSignal.NONCE_KEY, current + 1);
  }
}
