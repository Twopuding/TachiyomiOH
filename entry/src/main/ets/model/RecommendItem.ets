/** Community / tracker recommendation entry (aligned with SY exh.recs). */
export class RecommendItem {
  title: string = '';
  coverUrl: string = '';
  /** External URL or empty when only title is known. */
  url: string = '';
  sourceName: string = '';
}
