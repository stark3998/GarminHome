import Toybox.Application.Properties;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

class ApiClient {

    static function getBaseUrl() as String {
        var url = Properties.getValue("apiUrl");
        if (url == null || !(url instanceof String) || (url as String).equals("")) {
            return "";
        }
        return url as String;
    }

    static function getApiKey() as String {
        var key = Properties.getValue("apiKey");
        if (key == null || !(key instanceof String)) {
            return "";
        }
        return key as String;
    }

    static function isConfigured() as Boolean {
        var url = getBaseUrl();
        var key = getApiKey();
        return !url.equals("") && !key.equals("");
    }

    static function get(
        path as String,
        callback as Method(responseCode as Number, data as Dictionary or String or Null) as Void
    ) as Void {
        makeRequest(path, Communications.HTTP_REQUEST_METHOD_GET, null, callback);
    }

    static function post(
        path as String,
        body as Dictionary or Null,
        callback as Method(responseCode as Number, data as Dictionary or String or Null) as Void
    ) as Void {
        makeRequest(path, Communications.HTTP_REQUEST_METHOD_POST, body, callback);
    }

    static function makeRequest(
        path as String,
        method as Number,
        params as Dictionary or Null,
        callback as Method(responseCode as Number, data as Dictionary or String or Null) as Void
    ) as Void {
        var url = getBaseUrl() + path;
        var apiKey = getApiKey();

        var options = {
            :method => method,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            :headers => {
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON,
                "X-API-Key" => apiKey
            }
        } as Dictionary;

        Communications.makeWebRequest(url, params, options, callback);
    }
}
