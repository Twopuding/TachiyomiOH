import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'HttpClient';

export interface HttpRequestOptions {
  headers?: Record<string, string>;
  connectTimeoutMs?: number;
  readTimeoutMs?: number;
}

/**
 * Thin wrapper around HarmonyOS @kit.NetworkKit for manga source HTTP calls.
 */
export class HttpClient {
  private static instance: HttpClient | null = null;

  static getInstance(): HttpClient {
    if (HttpClient.instance === null) {
      HttpClient.instance = new HttpClient();
    }
    return HttpClient.instance;
  }

  async downloadArrayBuffer(url: string, options?: HttpRequestOptions): Promise<ArrayBuffer> {
    const client = http.createHttp();
    const emptyHeaders: Record<string, string> = {};
    const requestOptions: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: options?.headers ?? emptyHeaders,
      connectTimeout: options?.connectTimeoutMs ?? 15000,
      readTimeout: options?.readTimeoutMs ?? 60000,
      expectDataType: http.HttpDataType.ARRAY_BUFFER
    };
    try {
      const response = await client.request(url, requestOptions);
      const code = response.responseCode;
      if (code >= 200 && code < 300 && response.result instanceof ArrayBuffer) {
        return response.result as ArrayBuffer;
      }
      throw new Error(`HTTP ${code} for ${url}`);
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'Download failed: %{public}s — %{public}s', url, message);
      throw new Error(message);
    } finally {
      client.destroy();
    }
  }

  async get(url: string, options?: HttpRequestOptions): Promise<string> {
    return await this.requestText(url, http.RequestMethod.GET, undefined, options);
  }

  async postForm(url: string, body: string, options?: HttpRequestOptions): Promise<string> {
    const headers: Record<string, string> = { 'Content-Type': 'application/x-www-form-urlencoded' };
    if (options?.headers !== undefined) {
      const extra = options.headers;
      const keys = Object.keys(extra);
      for (let i = 0; i < keys.length; i++) {
        headers[keys[i]] = extra[keys[i]];
      }
    }
    const merged: HttpRequestOptions = {
      connectTimeoutMs: options?.connectTimeoutMs,
      readTimeoutMs: options?.readTimeoutMs,
      headers: headers
    };
    return await this.requestText(url, http.RequestMethod.POST, body, merged);
  }

  async postJson(url: string, body: string, options?: HttpRequestOptions): Promise<string> {
    return await this.requestText(url, http.RequestMethod.POST, body, options);
  }

  async put(url: string, body: string, options?: HttpRequestOptions): Promise<string> {
    return await this.requestText(url, http.RequestMethod.PUT, body, options);
  }

  async patch(url: string, body: string, options?: HttpRequestOptions): Promise<string> {
    const headers: Record<string, string> = { 'X-HTTP-Method-Override': 'PATCH' };
    if (options?.headers !== undefined) {
      const extra = options.headers;
      const keys = Object.keys(extra);
      for (let i = 0; i < keys.length; i++) {
        headers[keys[i]] = extra[keys[i]];
      }
    }
    const merged: HttpRequestOptions = {
      connectTimeoutMs: options?.connectTimeoutMs,
      readTimeoutMs: options?.readTimeoutMs,
      headers: headers
    };
    return await this.requestText(url, http.RequestMethod.POST, body, merged);
  }

  private async requestText(
    url: string,
    method: http.RequestMethod,
    body?: string,
    options?: HttpRequestOptions
  ): Promise<string> {
    const client = http.createHttp();
    const emptyHeaders: Record<string, string> = {};
    const requestOptions: http.HttpRequestOptions = {
      method,
      header: options?.headers ?? emptyHeaders,
      connectTimeout: options?.connectTimeoutMs ?? 15000,
      readTimeout: options?.readTimeoutMs ?? 30000,
      expectDataType: http.HttpDataType.STRING,
      extraData: body
    };
    try {
      const response = await client.request(url, requestOptions);
      const code = response.responseCode;
      if (code >= 200 && code < 300) {
        return (response.result as string) ?? '';
      }
      throw new Error(`HTTP ${code} for ${url}`);
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'Request failed: %{public}s — %{public}s', url, message);
      throw new Error(message);
    } finally {
      client.destroy();
    }
  }
}
