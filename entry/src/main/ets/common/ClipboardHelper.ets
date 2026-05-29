import { pasteboard } from '@kit.BasicServicesKit';

/** Copies plain text to the system clipboard. */
export class ClipboardHelper {
  static copyText(text: string): void {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data);
  }
}
