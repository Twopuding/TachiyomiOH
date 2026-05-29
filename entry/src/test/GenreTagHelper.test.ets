import { describe, it, expect } from '@ohos/hypium';
import { GenreTagHelper } from '../main/ets/common/GenreTagHelper';

export default function genreTagHelperTest(): void {
  describe('GenreTagHelper', () => {
    it('parseCommaSeparated', 0, () => {
      const tags = GenreTagHelper.parse('动作, 冒险，奇幻;科幻');
      expect(tags.length).assertEqual(4);
      expect(tags[0]).assertEqual('动作');
      expect(tags[3]).assertEqual('科幻');
    });

    it('joinRoundTrip', 0, () => {
      const joined = GenreTagHelper.join(['A', 'B']);
      expect(joined).assertEqual('A, B');
    });
  });
}
