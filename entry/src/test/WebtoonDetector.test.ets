import { describe, it, expect } from '@ohos/hypium';
import { WebtoonDetector } from '../main/ets/common/WebtoonDetector';
import { createManga } from '../main/ets/model/Manga';

export default function webtoonDetectorTest() {
  describe('WebtoonDetector', () => {
    it('detects_webtoon_from_title', 0, () => {
      const manga = createManga(0, 'Solo Leveling Webtoon', 'Author', 1, 'Source', 0, '', '', 0);
      expect(WebtoonDetector.isWebtoonManga(manga)).assertTrue();
    });

    it('detects_manhwa_genre', 0, () => {
      const manga = createManga(0, 'Tower of God', 'SIU', 1, 'MangaDex', 0, '', '', 0, '', '', '', 'manhwa, action');
      expect(WebtoonDetector.isWebtoonManga(manga)).assertTrue();
    });

    it('rejects_regular_manga', 0, () => {
      const manga = createManga(0, 'One Piece', 'Oda', 1, 'MangaDex', 0, '', 'shounen', 0);
      expect(WebtoonDetector.isWebtoonManga(manga)).assertFalse();
    });
  });
}
