#ifndef __UTILS_MQH__
#define __UTILS_MQH__

void Utils_Split(const string s, const char sep, string &out[])
{
   ArrayResize(out,0);
   int start=0;
   for(int i=0;i<StringLen(s);i++)
   {
      if(StringGetCharacter(s,i)==sep)
      {
         string part = StringSubstr(s,start,i-start);
         ArrayResize(out,ArraySize(out)+1);
         out[ArraySize(out)-1] = part;
         start = i+1;
      }
   }
   string last = StringSubstr(s,start);
   if(last!="" || StringLen(s)>0)
   {
      ArrayResize(out,ArraySize(out)+1);
      out[ArraySize(out)-1] = last;
   }
}

string Utils_Join(string &arr[], const char sep)
{
   string res="";
   string sepStr = CharToString(sep);
   for(int i=0;i<ArraySize(arr);i++)
   {
      res += arr[i];
      if(i<ArraySize(arr)-1) res += sepStr;
   }
   return res;
}

string Utils_TimeframeToString(ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
      default:         return "TF";
   }
}

int Utils_Digits(const string symbol)
{
   return (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
}

double Utils_Point(const string symbol)
{
   return SymbolInfoDouble(symbol, SYMBOL_POINT);
}

// Sederhana: ambil nilai double dari JSON tanpa parser formal
double Utils_JsonGetDouble(const string json, const string key)
{
   string pattern = StringFormat("\"%s\":", key);
   int pos = StringFind(json, pattern);
   if(pos<0) return 0.0;
   int start = pos + StringLen(pattern);
   int end = start;
   while(end<StringLen(json) && (StringGetCharacter(json,end)=='.' || (StringGetCharacter(json,end)>='0' && StringGetCharacter(json,end)<='9') || StringGetCharacter(json,end)=='-')) end++;
   string num = StringSubstr(json, start, end-start);
   return StrToDouble(num);
}

string Utils_JsonGetString(const string json, const string key)
{
   string pattern = StringFormat("\"%s\":\"", key);
   int pos = StringFind(json, pattern);
   if(pos<0) return "";
   int start = pos + StringLen(pattern);
   int end = StringFind(json, "\"", start);
   if(end<0) return "";
   return StringSubstr(json, start, end-start);
}

double Utils_ComputeRR(double entry, double sl, double tp, int direction)
{
   double risk = (direction==0)? (entry - sl) : (sl - entry); // BUY=0, SELL=1 in our enum order
   risk = MathAbs(risk);
   double reward = MathAbs(tp - entry);
   if(risk<=0.0) return 0.0;
   return reward / risk;
}

string Utils_EscapeJson(string s)
{
   // Escape karakter yang relevan untuk string JSON
   s = StringReplace(s, "\\", "\\\\");
   s = StringReplace(s, "\"", "\\\"");
   s = StringReplace(s, "\n", "\\n");
   s = StringReplace(s, "\r", "\\r");
   return s;
}

#endif // __UTILS_MQH__