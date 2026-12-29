# Added for Lysview Dual D05 by Armağan Öztürk on 2026-12-29. See D05-NOTICES.md.
"""Run each actual shut() against a simulated non-tunnelled OMX component.
Arguments: original 2.0.2 source directory, D04 Source.zip. No hardware or real OMX.
"""
import subprocess,sys,tempfile,zipfile
from pathlib import Path
original=Path(sys.argv[1])/'view/video.c'
with zipfile.ZipFile(sys.argv[2]) as z:
    old=z.read(next(n for n in z.namelist() if n.endswith('/view/video.c'))).decode()
mock=r"""
#include <stdio.h>
#include <assert.h>
#include "callback_gate.h"
#define LOG(...)
#define LOGD(...)
#define LOGE(...)
enum {STATE_LOADED=1,STATE_IDLE=2,STATE_RUN=3,MOST=32};
int at_state,remaining,requested,picture_mode,video_failed,lk,first_port,omx_open,decoder_quarantined;
int fault,delay,ready,freed,passed;
callback_gate gate;
int pool[64]; void *in_all[MOST], *out_all[MOST];
void lock_in(int*x){}void lock_out(int*x){}void wait_for_taker(void){assert(!picture_mode);}
void callbacks_close(void){callback_gate_close(&gate); assert(callback_gate_quiescent(&gate));}
void complete(int s){
 if(callback_gate_enter(&gate,1)){at_state=s;callback_gate_leave(&gate);}
}
int go_to(int s,const char*n){
 requested=s;
 if(fault==1 && s==STATE_IDLE)return -1;
 if(fault==2 && s==STATE_LOADED)return -1;
 if(s==STATE_IDLE && fault!=3)complete(s);
 return 0;
}
int reached(int s,const char*n){
 if(ready && s==STATE_LOADED && fault!=4)complete(s);
 return at_state==s;
}
int release(void*x,int p,void*b){
 assert(!picture_mode && requested==STATE_LOADED && remaining>0);
 assert(p==first_port+(((int*)b-pool)>=MOST));
 if(fault==5 && freed==1)return -1;
 freed++;remaining--;
 if(!remaining){ready=1;if(!delay && fault!=4)complete(STATE_LOADED);}
 return 0;
}
struct Decoder{int(*release)(void*,int,void*);} d={release},*dec;
int done(void*x){assert(!remaining && at_state==STATE_LOADED);return fault==6?-1:0;}
struct Lib{int(*release)(void*);int(*deinit)(void);}lib={done,0};
"""
runner=r"""
int main(){
 for(int i=0;i<1000+(VERSION==5?6:0);i++){
  fault=i<1000?0:i-999;
  delay=i%2;requested=ready=freed=video_failed=0;
  at_state=(i<1000 && i%3==0)?STATE_IDLE:STATE_RUN;
  omx_open=1;dec=&d;picture_mode=1;first_port=4;
  callback_gate_open(&gate,1);
  int count=1+i%MOST;remaining=2*count;
  for(int j=0;j<MOST;j++){
    in_all[j]=j<count?pool+j:0;out_all[j]=j<count?pool+MOST+j:0;
  }
  int result=shut();
  if(fault){assert(!result && video_failed && dec && !gate.enabled);continue;}
  if(VERSION==4){assert(!result && video_failed && remaining==2*count && dec);continue;}
  assert(!dec && !remaining && !video_failed && at_state==STATE_LOADED && !omx_open);
  if(VERSION==5)assert(result && !gate.enabled);
  passed++;
 }
 printf("version %d : %d/1000 clean shutdowns; %d expected quarantines; %d injected failures handled\n",VERSION,passed,VERSION==4?1000:0,VERSION==5?6:0);
}
"""
with tempfile.TemporaryDirectory() as tmp:
    for version,src in [(2,original.read_text()),(4,old),(5,Path('view/video.c').read_text())]:
        fn=src[src.index('static int shut(void)\n{'):].split('\n}',1)[0]+'\n}'
        file=Path(tmp,'test.c');exe=Path(tmp,'test')
        file.write_text(mock+fn+runner)
        subprocess.run(['clang','-std=c11','-O1','-Iview','-DVERSION='+str(version),'-fsanitize=address,undefined','-fno-sanitize-recover=all',str(file),'-o',str(exe)],check=True)
        subprocess.run([exe],check=True)
