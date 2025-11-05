#ifndef __LOGGER_MQH__
#define __LOGGER_MQH__

class Logger
{
private:
   int m_handle;
   string m_filename;

public:
   Logger(): m_handle(INVALID_HANDLE), m_filename("") {}

   bool Init(const string filename)
   {
      m_filename = filename;
      m_handle = FileOpen(m_filename, FILE_WRITE|FILE_READ|FILE_CSV|FILE_SHARE|FILE_ANSI);
      if(m_handle==INVALID_HANDLE)
      {
         Print("[Logger] Gagal membuka file: ", m_filename);
         return false;
      }
      FileSeek(m_handle, 0, SEEK_END);
      Info("Logger inisialisasi");
      return true;
   }

   void Close()
   {
      if(m_handle!=INVALID_HANDLE)
      {
         Info("Logger ditutup");
         FileClose(m_handle);
         m_handle = INVALID_HANDLE;
      }
   }

   void Info(const string msg)
   {
      Print("[INFO] ", msg);
      if(m_handle!=INVALID_HANDLE)
      {
         FileWrite(m_handle, TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS), "INFO", msg);
      }
   }

   void Error(const string msg)
   {
      Print("[ERROR] ", msg);
      if(m_handle!=INVALID_HANDLE)
      {
         FileWrite(m_handle, TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS), "ERROR", msg);
      }
   }

   void Warn(const string msg)
   {
      Print("[WARN] ", msg);
      if(m_handle!=INVALID_HANDLE)
      {
         FileWrite(m_handle, TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS), "WARN", msg);
      }
   }
};

#endif // __LOGGER_MQH__