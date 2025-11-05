#ifndef __HTTPCLIENT_MQH__
#define __HTTPCLIENT_MQH__

int HttpClient_PostJSON(const string url, const string &headers[], const int headers_count, const string body, string &response)
{
   char data[];
   StringToCharArray(body, data);
   char result[];
   string hdr = "";
   for(int i=0;i<headers_count;i++)
   {
      if(headers[i]!="")
         hdr += headers[i] + "\r\n";
   }
   int timeout = 5000;
   int res = WebRequest("POST", url, hdr, timeout, data, ArraySize(data), result, NULL);
   response = CharArrayToString(result);
   if(res==-1)
   {
      // Perlu menambahkan URL ke daftar WebRequest di Terminal Options
      return 0;
   }
   return res;
}

int HttpClient_Get(const string url, string &response)
{
   char result[];
   int timeout = 5000;
   int res = WebRequest("GET", url, "", timeout, NULL, 0, result, NULL);
   response = CharArrayToString(result);
   if(res==-1) return 0;
   return res;
}

#endif // __HTTPCLIENT_MQH__