import subprocess, os
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Rectangle, Polygon, Circle
OUT='/home/claude/rep/d'
EC='#1F2937'; FC='#F3F4F6'
plt.rcParams['font.family']='DejaVu Sans'
def q(s): return s.replace('\n','\\n')
HDR='''graph [fontname="DejaVu Sans", bgcolor=white, dpi=200, pad=0.25, fontsize=12];
node [fontname="DejaVu Sans", fontsize=11, style=filled, fillcolor="#F3F4F6", color="#1F2937", fontcolor=black];
edge [fontname="DejaVu Sans", fontsize=10, color="#1F2937", fontcolor=black];
'''
def dot(name, body, extra='', eng='dot'):
    src='digraph G {\n'+HDR+extra+'\n'+body+'\n}'
    open(f'{OUT}/{name}.dot','w').write(src)
    subprocess.run([eng]+(['-n2'] if eng=='neato' else [])+['-Tpng',f'{OUT}/{name}.dot','-o',f'{OUT}/{name}.png'],check=True)

# ---------- 1 Use case ----------
def usecase():
    b='''rankdir=LR; nodesep=0.2; ranksep=0.55;
node [shape=box, style="filled", fillcolor="#F3F4F6"];
User [label="<<abstract>>\\nUser"];
Student [label="Student"]; Teacher [label="Teacher"];
GH [label="<<system>>\\nGitHub REST API\\n& Webhooks"];
HE [label="<<system>>\\nHeuristic Evaluator"];
Student -> User [arrowhead=onormal]; Teacher -> User [arrowhead=onormal];
subgraph cluster_sys { label="ProjNaN Platform"; labeljust=l; style=solid; color="#1F2937"; fillcolor=white; bgcolor=white; fontsize=13;
node [shape=ellipse, fillcolor=white];
reg [label="Register / Login &\\nLink GitHub Handle"]; chat [label="Use Real-Time\\nProject Chat"];
tclass [label="Create Class &\\nJoin Code"]; tteam [label="Create Team"]; tver [label="Verify / Reject\\nTask Evidence"];
tmile [label="Complete Milestone\\n(+XP)"]; tarena [label="Manage Arena\\nChallenges"]; trev [label="Post Project Review"];
sjc [label="Join Class via Code"]; sjt [label="Join Class Team"]; stask [label="Create & Update\\nTasks"];
sev [label="Submit Task\\nEvidence"]; sheur [label="Compute Heuristic\\nConfidence Score"];
ssync [label="Sync GitHub\\nRepository"]; sxp [label="Credit Idempotent XP"]; sarena [label="Complete Arena\\nChallenge"];
}
edge [arrowhead=none];
User -> reg; User -> chat;
Teacher -> tclass; Teacher -> tteam; Teacher -> tver; Teacher -> tmile; Teacher -> tarena; Teacher -> trev;
Student -> sjc; Student -> sjt; Student -> stask; Student -> sev; Student -> ssync; Student -> sarena;
sev -> sheur [style=dashed, arrowhead=open, label="<<include>>"];
sxp -> ssync [style=dashed, arrowhead=open, label="<<extend>>", dir=forward];
sheur -> HE; ssync -> GH; sxp -> GH;
'''
    dot('01_usecase',b)

# ---------- helpers for matplotlib ----------
def arr(ax,pts,lw=1.2,dashed=False):
    for i in range(len(pts)-2):
        ax.plot([pts[i][0],pts[i+1][0]],[pts[i][1],pts[i+1][1]],color=EC,lw=lw,ls='--' if dashed else '-',solid_capstyle='butt')
    ax.annotate('',xy=pts[-1],xytext=pts[-2],arrowprops=dict(arrowstyle='-|>',color=EC,lw=lw,ls='--' if dashed else '-',shrinkA=0,shrinkB=0,mutation_scale=11))

# ---------- 2 swimlane ----------
def swim():
    fig=plt.figure(figsize=(9,11.8)); ax=fig.add_axes([0,0,1,1]); ax.set_xlim(0,12); ax.set_ylim(18.2,0); ax.axis('off')
    lanes=['Student','ProjNaN System','Heuristic Evaluator','Teacher']
    for i,l in enumerate(lanes):
        ax.add_patch(Rectangle((i*3+0.02,0.02),2.96,18.16,fc='white' if i%2==0 else '#FAFAFA',ec=EC,lw=1.2))
        ax.add_patch(Rectangle((i*3+0.02,0.02),2.96,0.6,fc=FC,ec=EC,lw=1.2))
        ax.text(i*3+1.5,0.32,l,ha='center',va='center',fontsize=11,fontweight='bold')
    def box(x,y,w,h,t,fs=10):
        ax.add_patch(FancyBboxPatch((x-w/2,y-h/2),w,h,boxstyle='round,pad=0,rounding_size=0.12',fc=FC,ec=EC,lw=1.2)); ax.text(x,y,t,ha='center',va='center',fontsize=fs)
    def dia(x,y,w,h,t):
        ax.add_patch(Polygon([(x,y-h/2),(x+w/2,y),(x,y+h/2),(x-w/2,y)],fc=FC,ec=EC,lw=1.2)); ax.text(x,y,t,ha='center',va='center',fontsize=9.5)
    W=2.4
    ax.add_patch(Circle((1.5,1.1),0.22,fc=EC,ec=EC))
    box(1.5,2.1,W,0.9,'Move task to\nIn Progress')
    box(1.5,3.45,W,1.2,'Enter evidence text\n(PR number, commit SHA,\ntest summary)',9.5)
    box(1.5,4.95,W,0.8,'Submit evidence')
    dia(4.5,5.8,2.5,1.3,'Evidence\nnon-empty?')
    box(4.5,7.5,W,0.9,'Return 400 error')
    box(1.5,7.5,W,0.9,'Revise evidence')
    box(7.5,5.8,W+0.2,0.8,'Initialise score\nto 0.50')
    box(7.5,7.0,W+0.2,0.8,'Length > 30 chars:\n+0.15',10)
    box(7.5,8.3,W+0.2,1.3,'PR found in\ngithub_activities:\n+0.25 verified,\n+0.10 pattern only',9.5)
    box(7.5,9.6,W+0.2,0.8,'Commit SHA pattern:\n+0.20')
    box(7.5,10.7,W+0.2,0.8,'Cap score at 1.00')
    box(4.5,12.0,W+0.2,1.4,'Set status to\nVerification Pending,\nsave verification,\nnotify Teacher',9.5)
    box(10.5,12.0,W,1.0,'Review evidence\nand confidence score',9.5)
    dia(10.5,13.5,2.2,1.1,'Approve?')
    box(4.5,14.8,W+0.2,1.1,'Set status to In Progress,\naward 0 XP,\nsend rejection notice',9)
    box(4.5,16.3,W+0.2,1.5,'Set status to Completed,\ncredit XP and points,\nrecord contribution,\nupdate project progress,\nnotify Student',9)
    box(1.5,14.8,W,0.9,'Refine work and\nresubmit')
    box(1.5,16.3,W,0.9,'Receive XP and\ncompletion notice')
    ax.add_patch(Circle((1.5,17.6),0.3,fc='white',ec=EC,lw=1.5)); ax.add_patch(Circle((1.5,17.6),0.18,fc=EC,ec=EC))
    arr(ax,[(1.5,1.32),(1.5,1.65)]); arr(ax,[(1.5,2.55),(1.5,2.85)]); arr(ax,[(1.5,4.05),(1.5,4.55)])
    arr(ax,[(2.7,4.95),(4.5,4.95),(4.5,5.15)])
    arr(ax,[(5.75,5.8),(6.2,5.8)]); ax.text(5.97,5.62,'Yes',fontsize=8.5,ha='center',va='bottom')
    arr(ax,[(4.5,6.45),(4.5,7.05)]); ax.text(4.58,6.75,'No',fontsize=8.5,va='center')
    arr(ax,[(3.3,7.5),(2.7,7.5)]); arr(ax,[(1.5,7.05),(1.5,5.35)])
    for a,b in [(5.8+0.4,7.0-0.4),(7.0+0.4,8.3-0.65),(8.3+0.65,9.6-0.4),(9.6+0.4,10.7-0.4)]: arr(ax,[(7.5,a),(7.5,b)])
    arr(ax,[(7.5,6.2),(7.5,6.6)])
    arr(ax,[(6.3,10.7),(4.5,10.7),(4.5,11.3)])
    arr(ax,[(5.8,12.0),(9.3,12.0)]); arr(ax,[(10.5,12.5),(10.5,12.95)])
    arr(ax,[(9.4,13.5),(4.5,13.5),(4.5,14.25)]); ax.text(7.0,13.35,'Reject',fontsize=9,ha='center',va='bottom')
    arr(ax,[(10.5,14.05),(10.5,16.3),(5.8,16.3)]); ax.text(10.6,15.0,'Approve',fontsize=9,va='center')
    arr(ax,[(3.2,14.8),(2.7,14.8)]); arr(ax,[(3.2,16.3),(2.7,16.3)]); arr(ax,[(1.5,16.75),(1.5,17.3)])
    fig.savefig(f'{OUT}/02_swimlane.png',dpi=200); plt.close(fig)

# ---------- DFDs ----------
def ent(id,l): return f'{id} [label="{q(l)}", shape=box, fillcolor=white, penwidth=2];\n'
def proc(id,l): return f'{id} [label="{q(l)}", shape=ellipse, fillcolor="#F3F4F6"];\n'
def store(id,code,l): return f'{id} [shape=plain, style="", label=<<TABLE BORDER="0" CELLBORDER="0" CELLSPACING="0" CELLPADDING="5" STYLE="rounded"><TR><TD BORDER="1" SIDES="TB" BGCOLOR="#F3F4F6"><B>{code}</B></TD><TD BORDER="1" SIDES="TBR" BGCOLOR="white">{l}</TD></TR></TABLE>>];\n'
def dfd0():
    b='rankdir=LR; nodesep=0.7; ranksep=1.5;\n'
    b+=ent('S','Student')+ent('T','Teacher')+ent('G','GitHub Cloud')
    b+='P [label="0.0\\nProjNaN\\nCollaborative\\nPlatform", shape=circle, fillcolor="#F3F4F6", fontsize=12, width=1.9];\n'
    b+='S -> P [label="Registration / auth,\\nclass code, team join,\\nevidence, chat messages"];\n'
    b+='P -> S [label="Project workspace,\\nconfidence score, verified\\nXP and ranks, notifications"];\n'
    b+='T -> P [label="Class / team setup,\\ntask and milestone definitions,\\nverification decisions, reviews"];\n'
    b+='P -> T [label="Class rosters,\\nverification queue,\\ncontribution analytics"];\n'
    b+='G -> P [label="Commits, pull requests,\\nissues, push webhooks"];\n'
    b+='P -> G [label="REST API sync\\nrequests (with PAT)"];\n'
    b+='{rank=same; S; T}\n'
    dot('03_dfd0',b)
def dfd1():
    b='rankdir=TB; nodesep=0.9; ranksep=1.3; newrank=true;\n'
    b+=ent('S','Student')+ent('T','Teacher')+ent('G','GitHub Cloud')
    b+=proc('P1','1.0\nAuth & Academic\nManagement')+proc('P2','2.0\nTask & Heuristic\nVerification')+proc('P4','4.0\nContribution &\nGamification Ledger')+proc('P5','5.0\nReal-Time Chat &\nNotifications')+proc('P3','3.0\nGitHub Sync &\nWebhook Processor')
    b+=store('D1','D1','users, classes, class_members,<BR/>teams, team_members')+store('D2','D2','projects, milestones,<BR/>tasks, task_verifications')+store('D4','D4','contributions,<BR/>arena_challenges,<BR/>achievements')+store('D5','D5','chat_channels,<BR/>chat_messages,<BR/>notifications')+store('D3','D3','repositories,<BR/>github_activities')
    b+='{rank=same; S; T; G}\n{rank=same; P1; P2; P3}\n{rank=same; P4; P5}\n{rank=same; D1; D2; D3}\n{rank=same; D4; D5}\n'
    b+='S -> T -> G [style=invis];\nP1 -> P2 -> P3 [style=invis];\nP4 -> P5 [style=invis];\nD1 -> D2 -> D3 [style=invis];\nD4 -> D5 [style=invis];\nP1 -> P4 [style=invis]; P3 -> P5 [style=invis];\n'
    e=[('S','P1','registration,\\nclass code,\\nteam join','forward'),('T','P1','class and\\nteam setup','forward'),('S','P2','evidence /\\nconfidence score','both'),('T','P2','definitions, decisions /\\nverification queue','both'),
       ('P4','S','XP, ranks','forward'),('P4','T','analytics','forward'),('S','P5','chat /\\nnotifications','both'),
       ('G','P3','commits, PRs,\\nissues, webhooks /\\nsync requests','both'),
       ('P1','D1','','both'),('P2','D2','','both'),('P4','D4','','both'),('P5','D5','','both'),('P3','D3','','both'),
       ('D3','P2','PR matches','forward'),('P2','P4','verified XP\\nevents','forward'),('P3','P4','contribution\\nevents','forward'),('P2','P5','alert\\ntriggers','forward'),('P3','P5','alert\\ntriggers','forward')]
    for s_,t,l,d in e: b+=f'{s_} -> {t} [label="{l}", dir={d}];\n'
    dot('04_dfd1',b)
def dfd2():
    b='rankdir=TB; nodesep=0.3; ranksep=0.8;\n'
    b+=ent('G','GitHub Cloud')
    b+=proc('P31','3.1\nFetch Repo Telemetry /\nVerify Webhook Signature')+proc('P32','3.2\nMatch Author &\nRetroactive Backfill')+proc('P33','3.3\nRecord Idempotent\nContribution')+proc('P34','3.4\nUpdate Sync Status')
    b+=store('D3','D3','repositories,<BR/>github_activities')+store('D1','D1','users, team_members')+store('D4','D4','contributions')
    for s,t,l in [('G','P31','commits, PRs, issues,\\nwebhook payloads'),('P31','G','sync requests (PAT)'),('D3','P31','repository record,\\nsecrets'),('P31','P32','raw activity'),('D1','P32','github_username,\\nusername, name'),
                  ('P32','D3','attributed activity rows'),('P32','P33','matched activity'),('P33','D4','external_id,\\nXP and points'),('P33','D1','updated XP and rank'),('P31','P34','fetch result'),('P34','D3','synced / error,\\nsync_error')]:
        b+=f'{s} -> {t} [label="{l}"];\n'
    dot('05_dfd2',b)

# ---------- class diagrams ----------
def cls(id,name,attrs,meths=()):
    ar=''.join(f'<TR><TD ALIGN="LEFT">+ {a}</TD></TR>' for a in attrs)
    mr=''.join(f'<TR><TD ALIGN="LEFT">+ {m}</TD></TR>' for m in meths)
    mid='<HR/>'+mr if mr else '<HR/><TR><TD> </TD></TR>' if False else ''
    return f'{id} [shape=plain, style="", label=<<TABLE BORDER="1" CELLBORDER="0" CELLSPACING="0" CELLPADDING="3" BGCOLOR="white"><TR><TD BGCOLOR="#F3F4F6"><B>{name}</B></TD></TR><HR/>{ar}{mid}</TABLE>>];\n'
def rel(a,b,ta='1',hb='*',lab='',arrow='none'):
    return f'{a} -> {b} [arrowhead={arrow}, taillabel="{ta}", headlabel="{hb}", label="{lab}", labeldistance=1.8, labelangle=20];\n'
def class1():
    b='rankdir=TB; nodesep=0.35; ranksep=0.8;\n'
    b+=cls('U','User',['id','name','username','github_username','email','role','xp','points','rank'])
    b+=cls('C','Class',['id','name','code','teacher_id'])
    b+=cls('T','Team',['id','name','class_id','leader_id'],['joinTeam(teamId, userId)'])
    b+=cls('P','Project',['id','name','team_id','class_id','progress','status'])
    b+=cls('M','Milestone',['id','project_id','title','xp_reward','status'])
    b+=cls('K','Task',['id','project_id','milestone_id','assigned_to_id','status','xp_value'])
    b+=cls('V','TaskVerification',['id','task_id','confidence_score','verification_state','verified_by_id'])
    b+=cls('F','Feedback',['id','project_id','teacher_id','content'])
    b+='{rank=same; U; C}\n{rank=same; T; P; F}\n{rank=same; M; K; V}\n'
    b+=rel('C','T','1','*','')+rel('U','C','*','*','enrols in')+rel('U','T','*','*','member of')+rel('T','P','1','*','')
    b+=rel('P','M','1','*','')+rel('P','K','1','*','')+rel('M','K','0..1','*','')+rel('K','V','1','*','')+rel('U','K','0..1','*','assigned to')+rel('P','F','1','*','')
    dot('06_class1',b)
def class2():
    b='rankdir=TB; nodesep=0.6; ranksep=1.0;\n'
    b+=cls('P','Project',['id','name']); b+=cls('U','User',['id','username','github_username'])
    b+=cls('R','Repository',['id','project_id','owner','repo_name','default_branch','sync_status','sync_error'],['syncRepository()'])
    b+=cls('A','GitHubActivity',['id','repository_id','user_id','activity_type','commit_hash','pr_number','author_username'],['reconcileUnattributedActivities()'])
    b+=cls('Co','Contribution',['id','user_id','project_id','activity_type','xp','points','external_id'],['recordContribution()'])
    b+=cls('Ar','ArenaChallenge',['id','title','xp_reward','difficulty'])
    b+=cls('UC','UserChallenge',['status','evidence'])
    b+=cls('Ac','Achievement',['id','user_id','title','xp_reward'])
    b+=cls('Ch','ChatChannel',['id','project_id','name','slug'])
    b+=cls('Cm','ChatMessage',['id','channel_id','user_id','content'])
    b+=cls('N','Notification',['id','user_id','message','is_read'])
    b+=rel('P','R','1','*')+rel('R','A','1','*')+rel('U','A','0..1','*')+rel('U','Co','1','*')+rel('P','Co','1','*')
    b+=rel('Ar','UC','1','*')+rel('U','UC','1','*')+rel('U','Ac','1','*')+rel('P','Ch','1','*')+rel('Ch','Cm','1','*')+rel('U','Cm','1','*')+rel('U','N','1','*')
    dot('07_class2',b)

# ---------- sequence ----------
def seq(name,lifes,steps,W=11.0,gap=2.0,dy=0.56,fs=8.2,unit=0.42):
    n=len(lifes); xs=[1.1+i*gap for i in range(n)]; tw=n*gap+0.2
    y=1.9; items=[]; frames=[]; stack=[]
    for s in steps:
        k=s[0]
        if k=='m':
            _,a,b,t,d=s; items.append(('m',y,a,b,t,d)); y+= dy+(0.28 if a==b else 0)
        elif k=='f': stack.append({'lab':s[1],'a':s[2],'b':s[3],'y0':y-0.2,'div':[]}); y+=0.62
        elif k=='e': stack[-1]['div'].append((y-0.05,s[1])); y+=0.85
        elif k=='x':
            f=stack.pop(); f['y1']=y-0.15; frames.append(f); y+=0.2
    yend=y+0.2
    H=yend*unit
    fig=plt.figure(figsize=(W,H)); ax=fig.add_axes([0,0,1,1]); ax.set_xlim(0,tw); ax.set_ylim(yend,0); ax.axis('off')
    for f in frames:
        x0=xs[f['a']]-0.55; x1=xs[f['b']]+0.55
        ax.add_patch(Rectangle((x0,f['y0']),x1-x0,f['y1']-f['y0'],fc='none',ec=EC,lw=1.1,zorder=1))
        ax.add_patch(Rectangle((x0,f['y0']),1.3,0.32,fc=FC,ec=EC,lw=1.1,zorder=2)); ax.text(x0+0.08,f['y0']+0.16,f['lab'].split('|')[0],fontsize=fs,fontweight='bold',va='center',zorder=3)
        if '|' in f['lab']: ax.text(x0+1.4,f['y0']+0.16,'['+f['lab'].split('|')[1]+']',fontsize=fs,va='center',zorder=3)
        for dy_,gl in f['div']:
            ax.plot([x0,x1],[dy_,dy_],color=EC,lw=1,ls='--',zorder=2); ax.text(x0+0.1,dy_+0.14,'['+gl+']',fontsize=fs,va='center',zorder=3)
    for i,l in enumerate(lifes):
        ax.plot([xs[i],xs[i]],[1.05,yend-0.1],color='#6B7280',lw=0.9,ls=(0,(4,3)),zorder=0)
        ax.add_patch(FancyBboxPatch((xs[i]-0.85,0.15),1.7,0.9,boxstyle='round,pad=0,rounding_size=0.08',fc=FC,ec=EC,lw=1.2,zorder=3))
        ax.text(xs[i],0.6,l,ha='center',va='center',fontsize=fs,fontweight='bold',zorder=4)
    for it in items:
        _,yy,a,b,t,d=it
        if a==b:
            x=xs[a]; ax.plot([x,x+0.7,x+0.7],[yy,yy,yy+0.28],color=EC,lw=1.1,zorder=2)
            ax.annotate('',xy=(x,yy+0.28),xytext=(x+0.7,yy+0.28),arrowprops=dict(arrowstyle='-|>',color=EC,lw=1.1,shrinkA=0,shrinkB=0,mutation_scale=9))
            ax.text(x+0.8,yy+0.14,t,fontsize=fs,va='center',ha='left',zorder=4,bbox=dict(fc='white',ec='none',pad=0.8))
        else:
            ax.annotate('',xy=(xs[b],yy),xytext=(xs[a],yy),arrowprops=dict(arrowstyle='-|>' if not d else '->',color=EC,lw=1.1,ls='--' if d else '-',shrinkA=0,shrinkB=0,mutation_scale=9),zorder=2)
            ax.text((xs[a]+xs[b])/2,yy-0.1,t,fontsize=fs,ha='center',va='bottom',zorder=4,bbox=dict(fc='white',ec='none',pad=0.6))
    fig.savefig(f'{OUT}/{name}.png',dpi=200); plt.close(fig)
def seq1():
    L=['Student','Teacher','Task Card UI','TaskController','RBAC Guard','TaskService','Heuristic\nEvaluator','SQLite DB']
    m=lambda a,b,t,d=False:('m',a,b,t,d)
    st=[m(0,2,'submit evidence'),m(2,3,'POST /api/tasks/:id/evidence'),m(3,5,'submitEvidence(taskId, text)'),m(5,6,'score(text, projectId)'),
        m(6,7,'query github_activities'),m(7,6,'PR / SHA matches',True),m(6,5,'confidence 0.50 to 1.00',True),m(5,7,'save Verification Pending + score'),
        m(3,2,'200 OK',True),m(2,0,'Awaiting Teacher Review',True),
        ('f','alt|student calls verify',0,4),m(0,3,'POST /api/tasks/:id/verify'),m(3,4,"authorizeRoles('teacher')"),m(4,0,'403 Forbidden',True),('x',),
        m(1,2,'click Confirm / Reject'),m(2,3,'POST /api/tasks/:id/verify {approved}'),m(3,4,"authorizeRoles('teacher')"),m(4,3,'allowed',True),m(3,5,'confirmVerification(taskId, approved)'),
        ('f','alt|approved = false',5,7),m(5,7,'status = In Progress, 0 XP awarded'),m(5,7,'notify Student (rejected)'),
        ('e','approved = true'),m(5,7,'status = Completed, credit XP and points'),m(5,7,'insert contribution (idempotent)'),m(5,7,'recalculate project progress %'),m(5,7,'notify Student (verified)'),('x',),
        m(3,2,'200 OK',True)]
    seq('08_seq1',L,st,unit=0.33,dy=0.54)
def seq2():
    L=['Student','Project UI','GitHubController','GitHubService','GitHub REST API','SQLite DB']
    m=lambda a,b,t,d=False:('m',a,b,t,d)
    st=[m(0,1,'click Sync Now'),m(1,2,'POST /api/github/:projectId/sync'),m(2,3,'syncRepository(projectId)'),m(3,4,'GET /commits, /pulls, /issues'),m(4,3,'recent activity',True),
        ('f','loop|each activity',3,5),m(3,3,'match author (github_username, username, name)'),m(3,5,'insert github_activities (unique external_id)'),m(3,5,'recordContribution() (+15 / +25 / +10 XP)'),('x',),
        m(3,5,'reconcileUnattributedActivities() for user_id IS NULL'),
        ('f','alt|sync succeeds',3,5),m(3,5,"sync_status = 'synced'"),('e','GitHub 404 or network failure'),m(3,5,"sync_status = 'error', store sync_error"),('x',),
        m(3,2,'result',True),m(2,1,'200 OK',True),m(1,0,'show sync status',True)]
    seq('09_seq2',L,st,W=10.2,gap=1.95,dy=0.58)

# ---------- collaboration ----------
def obj(id,l): return f'{id} [shape=box, label=<<U>{l}</U>>, fillcolor=white];\n'
def collab(name,objs,edges):
    b='splines=true;\n'
    for i,l,x,y in objs: b+=f'{i} [shape=box, label=<<U>{l}</U>>, fillcolor=white, pos="{x*72},{y*72}", fontsize=12];\n'
    for s_,t,l in edges: b+=f'{s_} -> {t} [label="{l}", arrowhead=open, fontsize=10];\n'
    dot(name,b,eng='neato')
def collab1():
    collab('10_collab1',[('T',':Teacher',0.8,3.2),('C',':TaskController',3.9,3.2),('R',':RBACMiddleware',3.9,5.4),('S',':TaskService',7.2,3.2),('Pg',':ProgressService',3.9,0.6),('D',':Database',7.2,0.6)],
      [('T','C','1: POST\\n/api/tasks/:id/verify'),('C','R',"2: authorizeRoles('teacher')"),('C','S','3: confirmVerification\\n(taskId, approved, teacherId)'),('S','D','4: updateTaskStatus\\nAndVerification()'),('S','Pg','5: recordContribution\\n(userId, projectId, xp)'),('Pg','D','6: updateUserXpAndRank()')])
def collab2():
    collab('11_collab2',[('S',':Student',0.8,2.0),('CC',':ClassController',3.9,3.8),('D',':Database',7.4,3.8),('TC',':TeamController',3.9,0.4),('TS',':TeamService',7.4,0.4)],
      [('S','CC','1: POST /api/classes/join\\n(code)'),('CC','D','2: insertClassMember\\n(classId, userId)'),('S','TC','3: POST\\n/api/teams/:id/join'),('TC','TS','4: joinTeam\\n(teamId, userId)'),('TS','D','5: verifyClassEnrollment()\\ninsertTeamMember()')])

# ---------- state ----------
def state1():
    b='rankdir=TB; nodesep=0.6; ranksep=0.7;\n'
    b+='s0 [shape=circle, label="", width=0.25, fillcolor="#1F2937"]; s1 [shape=doublecircle, label="", width=0.25, fillcolor="#1F2937"];\n'
    for i,l in [('P','Planned'),('I','In Progress'),('V','Verification\\nPending'),('Cm','Completed')]: b+=f'{i} [shape=box, style="rounded,filled", label="{l}", width=1.4, height=0.7];\n'
    b+='s0 -> P; P -> I [label="student starts task"]; I -> V [label="submitEvidence()\\n[evidence non-empty]"];\n'
    b+='V -> Cm [label="confirmVerification(approved = true)\\n[role == teacher]"]; V -> I [label="confirmVerification(approved = false)\\n[role == teacher]", constraint=false]; Cm -> s1;\n'
    dot('12_state1',b)
def state2():
    b='rankdir=TB; nodesep=1.2; ranksep=0.9;\n'
    b+='s0 [shape=circle, label="", width=0.25, fillcolor="#1F2937"];\n'
    for i,l in [('Id','idle'),('Sy','syncing'),('Ok','synced'),('Er','error')]: b+=f'{i} [shape=box, style="rounded,filled", label="{l}", width=1.3, height=0.7];\n'
    b+='s0 -> Id; Id -> Sy [label="connectRepository() /\\nSync Now"]; Sy -> Ok [label="API fetch succeeds,\\nDB reconciled"]; Sy -> Er [label="API 404 / network error\\n[store sync_error]"];\n'
    b+='Ok -> Sy [label="manual re-sync", constraint=false]; Er -> Sy [label="manual re-sync", constraint=false];\n'
    dot('13_state2',b)

# ---------- component / deployment ----------
def comp():
    b='rankdir=TB; nodesep=0.3; ranksep=0.9; compound=true;\nnode [shape=component, fillcolor=white];\n'
    b+='''subgraph cluster_c { label="Client: React 19 + Vite SPA"; labeljust=l; bgcolor="#F9FAFB"; style=solid;
 Pages [label="Pages\\n(Dashboard, Project, Tasks,\\nArena, Profile, Chat)"]; Auth [label="AuthContext"]; Api [label="API Client\\n(client.js)"]; Sse [label="SSE Stream Client"]; }
subgraph cluster_s { label="Server: Express.js on Node 22"; labeljust=l; bgcolor="#F9FAFB"; style=solid;
 Mw [label="Security Middleware\\n(JWT, RBAC, IDOR guard,\\nrate limiter, XSS sanitizer)"];
 Svc [label="Domain Services\\n(Auth, Class, Team, Project, Task,\\nGitHub, Progress, Chat, Gamification)"];
 Ws [label="WebSocket Server\\n(/ws/chat)"]; }
subgraph cluster_p { label="Persistence"; labeljust=l; bgcolor="#F9FAFB"; Db [shape=cylinder, label="node:sqlite\\n(WAL mode, 20 tables)"]; }
subgraph cluster_x { label="External"; labeljust=l; bgcolor="#F9FAFB"; Gh [label="GitHub REST API v3\\n& Push Webhooks"]; }
Pages -> Auth; Pages -> Api; Pages -> Sse;
Api -> Mw [label="HTTPS REST + JWT"]; Sse -> Mw [label="SSE"]; Sse -> Ws [label="WSS"];
Mw -> Svc; Ws -> Svc; Svc -> Db [label="SQL"]; Svc -> Gh [label="REST sync", dir=both]; Gh -> Mw [label="HMAC-SHA256\\nwebhooks", style=dashed];
'''
    dot('14_component',b)
def deploy():
    b='rankdir=TB; nodesep=0.9; ranksep=1.2;\nnode [shape=box3d, fillcolor="#F3F4F6"];\n'
    b+='''B [label="<<device>>\\nUser Browser\\n\\nReact 19 SPA"];
V [label="<<cloud>>\\nVercel Edge / Static Host\\n\\nserves code/src/frontend/dist\\nSPA rewrite via vercel.json"];
N [label="<<server>>\\nNode.js 22+ Application Host\\n\\nExpress API, /ws/chat, trust proxy\\npersistent disk /data/projnan.sqlite"];
G [label="<<external>>\\nGitHub Cloud\\n\\nREST API v3\\nHMAC-SHA256 webhooks"];
B -> V [label="HTTPS (static assets)", dir=both];
B -> N [label="HTTPS / SSE / WSS", dir=both];
N -> G [label="REST sync requests", dir=both];
G -> N [label="POST /api/github/webhook", style=dashed];
'''
    dot('15_deploy',b)

for f in [usecase,swim,dfd0,dfd1,dfd2,class1,class2,seq1,seq2,collab1,collab2,state1,state2,comp,deploy]: f()
print(sorted(os.listdir(OUT)))
