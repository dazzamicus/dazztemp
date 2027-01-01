-- DAZZ  /  TEMPO     Full source: PART 1 is Tempo, PART 2 is the key screen.
-- Private copy. It holds the whole script, so anyone who has it can skip the key.

-- ============================================================
-- PART 1: TEMPO (menu, live monitor, autoplay)
-- Runs only when PART 2 accepts a key.
-- ============================================================
local function startTempo()
-- DAZZ  /  TEMPO     Jazz Band Simulator
-- F6: toggle play     Right Ctrl: menu     End: unload
-- Visible GUI only. Uses VirtualInput for the game viewport. No chart or sound data.
if game.PlaceId ~= 115705328300641 then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{Title="Dazz Tempo",Text="Open Jazz Band Simulator first."})
    end)
    return
end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Tween=game:GetService("TweenService")
local Http=game:GetService("HttpService")
local gui=Players.LocalPlayer:WaitForChild("PlayerGui")
local env=type(getgenv)=="function" and getgenv() or {}
local token=env.SNStop or 0
local old=gui:FindFirstChild("DazzTempo")
if old then old:Destroy() end

local rgb,px,dim=Color3.fromRGB,UDim2.fromOffset,UDim2.new
local win,ui={_shown=true},{}
local on,focused,stopped=false,true,false
local t,paintAt,layoutAt=0,0,0
local track,line,lastW,lastH=nil,nil,nil,nil
local lanes,objects,trails,keys,held,links={},{},{},{},{},{}
local live,status,reason=false,"OFF",""
local hits,holds,late=0,0,0
local velocity,offset,releaseMs,tapMs=0,0,0,28
local showPanel,rightSide,doHolds,doFlicks=true,false,true,true
local playKey,menuKey=Enum.KeyCode.F6,Enum.KeyCode.RightControl
local background=true
local device=nil
local function listen(signal,fn)
    table.insert(links,signal:Connect(fn))
end
local function child(parent,...)
    for i=1,select("#",...) do
        if not parent then return nil end
        local name=select(i,...)
        parent=parent:FindFirstChild(name)
    end
    return parent
end
local function visible(o)
    if not o or not o.Parent then return false end
    while o and o~=gui do
        if o:IsA("GuiObject") and not o.Visible then return false end
        if o:IsA("ScreenGui") and not o.Enabled then return false end
        o=o.Parent
    end
    return o==gui
end

-- Printing. Each pressing is two inks on a coloured sleeve; everything is tinted by role.
local pressings={
    Blue={bg=rgb(29,62,158),deep=rgb(17,38,104),ink=rgb(244,241,232),hot=rgb(255,196,44)},
    Cherry={bg=rgb(170,35,30),deep=rgb(108,18,18),ink=rgb(251,241,230),hot=rgb(250,186,198)},
    Bottle={bg=rgb(14,82,65),deep=rgb(7,50,40),ink=rgb(240,241,226),hot=rgb(255,152,96)},
    Black={bg=rgb(23,23,25),deep=rgb(46,46,51),ink=rgb(238,236,230),hot=rgb(238,82,56)}
}
local black=rgb(14,14,16)
local press="Blue"
local tinted={}
local function ink(role)
    local p=pressings[press]
    if role=="soft" then return p.ink:Lerp(p.bg,0.26) end
    return p[role] or black
end
local function tint(o,prop,role)
    tinted[o]=tinted[o] or {}
    tinted[o][prop]=role
    o[prop]=ink(role)
    return o
end
local function reprint()
    for o,props in pairs(tinted) do
        for prop,role in pairs(props) do o[prop]=ink(role) end
    end
    paintAt=0
end
local poster=Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Bold)
local medium=Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Medium)
local body=Font.new("rbxasset://fonts/families/RobotoCondensed.json",Enum.FontWeight.Regular)
local L,C,R=Enum.TextXAlignment.Left,Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function make(class,parent,fields)
    local o=Instance.new(class)
    for k,v in pairs(fields) do o[k]=v end
    o.Parent=parent
    return o
end
local function rect(parent,x,y,w,h,role,r)
    local o=make("Frame",parent,{Position=px(x,y),Size=px(w,h),BorderSizePixel=0})
    if role then tint(o,"BackgroundColor3",role) else o.BackgroundTransparency=1 end
    if r then make("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
    return o
end
local function label(parent,text,x,y,w,h,size,role,face,align)
    return tint(make("TextLabel",parent,{Position=px(x,y),Size=px(w,h),BackgroundTransparency=1,
        Text=text,TextSize=size,FontFace=face or body,TextXAlignment=align or L,
        TextTruncate=Enum.TextTruncate.AtEnd}),"TextColor3",role)
end
local function hit(parent,x,y,w,h,fn)
    local o=make("TextButton",parent,{Position=px(x,y),Size=px(w,h),BackgroundTransparency=1,
        Text="",AutoButtonColor=false,BorderSizePixel=0})
    if fn then listen(o.Activated,fn) end
    return o
end
local function glide(o,time,props,style)
    Tween:Create(o,TweenInfo.new(time,style or Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props):Play()
end
local function keyName(code)
    local short={RightControl="R Ctrl",LeftControl="L Ctrl",RightShift="R Shift",LeftShift="L Shift",
        RightAlt="R Alt",LeftAlt="L Alt",Insert="Ins",Delete="Del",PageUp="PgUp",PageDown="PgDn"}
    return short[code.Name] or code.Name
end

-- The sheen and grooves stay still while the paper label turns, like light on a real record.
local function vinyl(parent,d)
    local disc=make("Frame",parent,{AnchorPoint=Vector2.new(0.5,0.5),Size=px(d,d),
        BackgroundColor3=rgb(255,255,255),BorderSizePixel=0})
    make("UICorner",disc,{CornerRadius=UDim.new(0.5,0)})
    local a,b=rgb(13,13,15),rgb(62,62,69)
    make("UIGradient",disc,{Rotation=38,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(0.36,a),ColorSequenceKeypoint.new(0.5,b),
        ColorSequenceKeypoint.new(0.64,a),ColorSequenceKeypoint.new(1,a)})})
    for _,size in ipairs({0.95,0.87,0.8,0.71,0.64,0.55,0.48}) do
        local groove=make("Frame",disc,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
            Size=dim(size,0,size,0),BackgroundTransparency=1})
        make("UICorner",groove,{CornerRadius=UDim.new(0.5,0)})
        make("UIStroke",groove,{Thickness=1,Color=black,Transparency=0.25})
    end
    local paper=tint(make("Frame",disc,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
        Size=dim(0.37,0,0.37,0),BorderSizePixel=0}),"BackgroundColor3","hot")
    make("UICorner",paper,{CornerRadius=UDim.new(0.5,0)})
    local n=d*0.37
    local name=label(paper,"TEMPO",0,n*0.1,n,n*0.26,n*0.25,"on",poster,C)
    local part=label(paper,"",n*0.12,n*0.66,n*0.76,n*0.18,n*0.14,"on",body,C)
    local hole=make("Frame",paper,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
        Size=dim(0.09,0,0.09,0),BackgroundColor3=black,BorderSizePixel=0})
    make("UICorner",hole,{CornerRadius=UDim.new(0.5,0)})
    return {disc=disc,paper=paper,part=part,name=name}
end

local screen=make("ScreenGui",gui,{Name="DazzTempo",ResetOnSpawn=false,DisplayOrder=60,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling})

-- Live monitor: a seven-inch single beside the highway.
local CARD_W,CARD_H=248,206
local card=rect(screen,0,0,CARD_W,CARD_H)
card.Name="Live monitor"
local scaler=make("UIScale",card,{Scale=1})
local single=vinyl(card,128)
single.disc.Position=px(172,96)
local jacket=rect(card,0,62,CARD_W,144,"bg",2)
jacket.ZIndex=2
rect(jacket,0,0,5,144,"deep")
local grade=label(jacket,"",17,4,150,54,48,"ink",poster)
local rank=label(rect(jacket,186,13,48,34,"hot"),"",0,-1,48,34,26,"on",poster,C)
local chair=label(jacket,"",18,53,214,18,15,"soft")
local footer=label(jacket,"",18,118,128,18,14,"soft")
local timingNote=label(jacket,"",120,118,114,18,14,"hot",medium,R)
local lights={}
local function light(i)
    if lights[i] then return lights[i] end
    local key=rect(jacket,0,77,45,36,"deep")
    local txt=label(key,"",0,-1,45,36,22,"ink",poster,C)
    lights[i]={box=key,txt=txt}
    return lights[i]
end
local function dock()
    local w=screen.AbsoluteSize.X
    local h=screen.AbsoluteSize.Y
    local room=math.min(w*0.28,h*0.35)
    if track and track.Parent then
        local p,size=track.AbsolutePosition,track.AbsoluteSize
        room=math.min(room,(rightSide and (w-p.X-size.X) or p.X)-26)
    end
    scaler.Scale=math.clamp(room/CARD_W,0.5,1)
    card.Visible=showPanel and room>=124
    card.AnchorPoint=Vector2.new(rightSide and 1 or 0,0.5)
    card.Position=dim(rightSide and 1 or 0,rightSide and -16 or 16,0.42,0)
end
local function setStatus(s,msg)
    if status~=s or reason~=msg then paintAt=0 end
    status,reason=s,msg
end
local function textOf(box)
    if not box then return "" end
    for _,v in ipairs(box:GetChildren()) do
        if v:IsA("TextLabel") and v.Visible and v.TextTransparency<0.92 and v.Text~="" and v.Name~="Star" then
            return (v.Text:gsub("<.->",""))
        end
    end
    return ""
end
local record,spinning=nil,nil
local function paint()
    paintAt=t+0.07
    local role=child(gui,"JBS_UI","Root","HUD","Side","Dock","Band","Status")
    local job=role and role.Text or ""
    if job=="" or job:lower():find("musicians",1,true) then job=track and "On stage" or "Backstage" end
    chair.Text=job
    local score=track and textOf(track:FindFirstChild("TopStrip")) or ""
    local number,letter=score:match("^%s*([%d%.]+%%)%s*(.-)%s*$")
    grade.Text=number or (score~="" and score) or "Tempo"
    rank.Text=letter or ""
    rank.Parent.Visible=rank.Text~=""
    single.part.Text=job
    local total=#lanes
    local width=math.floor((217-5*(math.max(total,1)-1))/math.max(total,1))
    for i=1,math.max(#lights,total) do
        local dot=light(i)
        local lane=lanes[i]
        dot.box.Visible=lane~=nil
        if lane then
            local lit=held[lane.key]~=nil or (lane.flash or 0)>t
            dot.box.Size=px(width,lit and 33 or 36)
            dot.box.Position=px(17+(i-1)*(width+5),lit and 80 or 77)
            dot.txt.Size=px(width,lit and 33 or 36)
            dot.txt.Text=lane.short
            tint(dot.box,"BackgroundColor3",lit and "hot" or "deep")
            tint(dot.txt,"TextColor3",lit and "on" or "ink")
        end
    end
    local message=live and track and textOf(track:FindFirstChild("TimingReadout")) or ""
    timingNote.Text=message
    if total==0 then
        footer.Position=px(18,84)
        footer.Size=px(214,18)
    else
        footer.Position=px(18,118)
        footer.Size=px(message~="" and 108 or 214,18)
    end
    footer.Text=live and string.format("%d notes, %d holds",hits,holds) or reason
    if live~=spinning then
        spinning=live
        glide(single.disc,0.7,{Position=px(172,live and 64 or 96)})
        if record then glide(record.disc,0.9,{Position=px(live and 612 or 488,204)}) end
    end
    if record and win._shown then
        record.part.Text=job
        ui.status.Text=status=="LIVE" and "Playing" or status=="OFF" and "Stopped" or status:sub(1,1)..status:sub(2):lower()
        ui.chair.Text=job
        ui.detail.Text=reason
        ui.hits.Text,ui.holds.Text,ui.late.Text=tostring(hits),tostring(holds),tostring(late)
    end
end

-- Keep only transient control state, never a sequence of notes.
local function connectKeyboard()
    if device then return true end
    local ok,value=pcall(function() return UIS:CreateVirtualInput() end)
    if ok and value then device=value return true end
    return false
end
local function lift(key)
    if not held[key] then return true end
    local ok=pcall(function() device:SendKey(false,key,false) end)
    if ok then held[key]=nil end
    return ok
end
local function releaseAll()
    for key in pairs(held) do lift(key) end
end
local function pause()
    if live or next(held) then releaseAll() end
    live=false
end
local function fault(msg)
    on=false
    pause()
    if ui.play then ui.play:Set(false,true) end
    setStatus("ERROR",msg)
end
local function stop(destroying)
    if stopped then return end
    stopped=true
    on=false
    pause()
    for _,link in ipairs(links) do link:Disconnect() end
    table.clear(links)
    if screen.Parent and not destroying then screen:Destroy() end
    win:SaveConfig()
end
listen(screen.Destroying,function() stop(true) end)
listen(UIS.WindowFocusReleased,function() focused=false if not background then pause() end end)
listen(UIS.WindowFocused,function() focused=true end)

-- Read the lane labels at the judgement line, independently of the instrument.
local function centerX(o) return o.AbsolutePosition.X+o.AbsoluteSize.X*0.5 end
local function centerY(o) return o.AbsolutePosition.Y+o.AbsoluteSize.Y*0.5 end
local function decode(s)
    local k=s:upper():gsub("%s+","")
    if k:match("^[A-Z]$") then return Enum.KeyCode[k],k end
    local extras={[";"]="Semicolon",[","]="Comma",["."]="Period",["["]="LeftBracket",["]"]="RightBracket",["SPACE"]="Space"}
    if extras[k] then return Enum.KeyCode[extras[k]],k end
end
local function findTrack()
    local h=child(gui,"JBS_Rhythm","Highway")
    if h and visible(h) and h:FindFirstChild("HitLine") then return h end
    for _,g in ipairs(gui:GetChildren()) do
        if g:IsA("ScreenGui") and g.Enabled and g.Name:sub(1,4)=="JBS_" then
            local alt=g:FindFirstChild("Highway",true)
            if alt and visible(alt) and alt:FindFirstChild("HitLine") then return alt end
        end
    end
end
local function inspect()
    layoutAt=t+0.45
    local h=findTrack()
    if h~=track then
        pause()
        track,line=h,h and h:FindFirstChild("HitLine")
        lanes,objects,trails,keys={},{},{},{}
        velocity=0
        paintAt=0
    end
    dock()
    if not track then return end
    line=track:FindFirstChild("HitLine")
    if not line then return end
    local pads,labels,newNotes,newBars={},{},{},{}
    local previous={}
    for _,s in ipairs(objects) do previous[s.obj]=s end
    local bar=nil
    for _,o in ipairs(track:GetChildren()) do
        if not o:IsA("GuiObject") then continue end
        local name=o.Name
        if name:match("^Pad%d+$") and o.AbsoluteSize.X>1 then
            table.insert(pads,{x=centerX(o),w=o.AbsoluteSize.X,pad=o})
        elseif o:IsA("TextLabel") and o.Visible and math.abs(centerY(o)-centerY(line))<math.max(24,track.AbsoluteSize.Y*0.05) then
            local key,short=decode(o.Text)
            if key then table.insert(labels,{x=centerX(o),key=key,short=short,obj=o}) end
        elseif name=="Trail" then
            bar=o
            table.insert(newBars,o)
        elseif name=="Note" or name=="FlickTarget" then
            local s=previous[o] or {obj=o,used=false}
            s.flick=name=="FlickTarget"
            s.bar=not s.flick and bar or nil
            table.insert(newNotes,s)
        end
    end
    if #pads==0 and #labels>0 then
        for _,label in ipairs(labels) do table.insert(pads,{x=label.x,w=track.AbsoluteSize.X/#labels}) end
    end
    table.sort(pads,function(a,b) return a.x<b.x end)
    local distinct={}
    local valid=#pads>0 and #pads<=8
    for _,pad in ipairs(pads) do
        local closest=pad.w*0.45
        for _,label in ipairs(labels) do
            local d=math.abs(label.x-pad.x)
            if d<closest then
                closest=d
                pad.key,pad.short,pad.label=label.key,label.short,label.obj
            end
        end
        if not pad.key or distinct[pad.key] then valid=false break end
        distinct[pad.key]=true
    end
    if not valid then pads={} end
    local changed=#pads~=#lanes or lastW~=track.AbsoluteSize.X or lastH~=track.AbsoluteSize.Y
    for i,pad in ipairs(pads) do
        local oldLane=lanes[i]
        if not oldLane or oldLane.key~=pad.key then changed=true
        else pad.flash=oldLane.flash end
    end
    if changed then
        pause()
        velocity=0
        for _,s in ipairs(newNotes) do s.y=nil end
    end
    lastW,lastH=track.AbsoluteSize.X,track.AbsoluteSize.Y
    lanes,objects,trails,keys=pads,newNotes,newBars,distinct
end
local function nearLane(x)
    for i,lane in ipairs(lanes) do
        if math.abs(x-lane.x)<lane.w*0.47 then return i end
    end
end
local function matchingBar(s,x,y,tolerance)
    if not doHolds or s.flick then return nil end
    local function linked(o)
        if not o or o.Parent~=track or not o.Visible or o.AbsoluteSize.Y<4 then return false end
        return math.abs(centerX(o)-x)<tolerance and math.abs(o.AbsolutePosition.Y+o.AbsoluteSize.Y-y)<tolerance
    end
    if linked(s.bar) then return s.bar end
    for _,o in ipairs(trails) do if linked(o) then return o end end
end
local function strike(lane,bar)
    local key=lane.key
    local prev=held[key]
    if prev then
        if t-prev.began<0.014 then return end
        if not lift(key) then fault("Release blocked. Toggle again.") return end
    end
    if not pcall(function() device:SendKey(true,key,false) end) then
        fault("Keyboard unavailable. Check focus.")
        return
    end
    held[key]={began=t,bar=bar,release=t+tapMs/1000}
    lane.flash=t+0.12
    hits+=1
    if bar then holds+=1 end
end
local function finishHolds(target)
    for key,v in pairs(held) do
        local bar=v.bar
        local done=false
        if bar then
            -- A press can be predicted. Keep a sustain down until the tail actually arrives.
            local ending=bar.Parent~=track or not bar.Visible or bar.AbsoluteSize.Y<=0
                or bar.AbsolutePosition.Y>=target
            if ending and not v.endTime then v.endTime=t+releaseMs/1000 end
            done=(v.endTime~=nil and t>=v.endTime) or t-v.began>30
        else done=t>=v.release end
        if done and not lift(key) then fault("Waiting to release keys") return end
    end
end
local function cycle(dt)
    local target=centerY(line)
    local frameLead=math.min(dt*0.65,0.014)
    local ahead=frameLead+offset/1000
    finishHolds(target)
    if not on then return end
    local height=track.AbsoluteSize.Y
    local limit=math.max(9,height*0.022)
    -- Only current pixel positions and a rolling speed estimate are needed.
    for _,s in ipairs(objects) do
        local o=s.obj
        if not o.Parent or not o.Visible or (s.flick and not doFlicks) then
            s.y=nil
            s.used=false
            continue
        end
        local y=centerY(o)
        local x=centerX(o)
        local i=nearLane(x)
        if not i or y<track.AbsolutePosition.Y-40 then
            s.y=nil
            s.used=false
            continue
        end
        local prev=s.y
        if prev and (s.index~=i or y<prev-limit or y-prev>height*0.35) then
            prev=nil
            s.used=false
        end
        if prev and y>prev and dt>0 then
            local rate=(y-prev)/dt
            if rate>height*0.08 and rate<height*6 then
                velocity=velocity==0 and rate or velocity+0.09*(rate-velocity)
            end
        end
        s.y,s.index=y,i
        if s.used or not prev then continue end
        local aim=target-velocity*ahead
        if y>=aim and y>=prev and (y>prev or prev<target) then
            s.used=true
            if y-aim<=math.max(limit,velocity*0.058) then
                local lane=lanes[i]
                local bar=matchingBar(s,x,y,math.max(5,o.AbsoluteSize.X*0.35))
                strike(lane,bar)
                if not on then break end
            else late+=1 end
        end
    end
end
local function pauseReason()
    if not focused and not background then return "Focus Roblox to resume" end
    if GuiService.MenuIsOpen then return "Close the Roblox menu to resume" end
    if UIS:GetFocusedTextBox() then return "Leave the text box to resume" end
    local root=child(gui,"JBS_UI","Root")
    if visible(child(root,"Modal","AfkBanner")) then return "Clear the AFK prompt to resume" end
end
local function tick(dt)
    if stopped then return end
    if not screen.Parent or (env.SNStop or 0)~=token then stop(false) return end
    t+=dt
    if t>=layoutAt or (track and not track.Parent) then inspect() end
    local pending=on and track and pauseReason()
    if not on then
        pause()
        if status~="ERROR" then setStatus("OFF",keyName(playKey).." starts autoplay") end
    elseif not track or not visible(track) or not line or not line.Parent or not line.Visible then
        pause()
        setStatus("READY","Waiting for the note highway")
    elseif not lanes[1] then
        pause()
        setStatus("WAITING","Reading lane keys")
    elseif pending then
        pause()
        setStatus("PAUSED",pending)
    elseif dt>0.15 then
        pause()
        setStatus("RESYNC","Recovering after a slow frame")
    else
        if not live then
            for _,s in ipairs(objects) do s.y=nil end
            live=true
        end
        setStatus("LIVE",keyName(playKey).." stops autoplay")
        cycle(dt)
    end
    if t>=paintAt then paint() end
end
-- Menu: a twelve-inch sleeve. The record slides out on the right while Tempo plays.
local W,H=640,408
local root=rect(screen,0,0,W,H)
root.Name="Menu"
root.AnchorPoint=Vector2.new(0.5,0.5)
root.Position=dim(0.5,0,0.5,0)
root.ZIndex=5
local zoom=make("UIScale",root,{Scale=1})
record=vinyl(root,372)
record.disc.Position=px(488,204)
local sleeve=rect(root,0,0,W,H,"bg",2)
sleeve.ZIndex=2
rect(sleeve,0,0,7,H,"deep")
local function fit()
    local s=screen.AbsoluteSize
    return math.clamp(math.min(s.X/1180,s.Y/720),0.55,1.2)
end

local settings
local dirty=nil
local function touched() dirty=t+0.6 end
function win:SaveConfig()
    dirty=nil
    if type(writefile)~="function" then return false end
    return (pcall(function()
        if type(makefolder)=="function" and not (type(isfolder)=="function" and isfolder("DazzTempo")) then makefolder("DazzTempo") end
        writefile("DazzTempo/settings.json",Http:JSONEncode(settings()))
    end))
end
function win:Toggle(v)
    if v==nil then v=not self._shown end
    self._shown=v
    root.Visible=v
    if not v then return end
    paintAt=0
    zoom.Scale=fit()*0.95
    glide(zoom,0.28,{Scale=fit()})
    for i,letter in ipairs(ui.letters) do
        letter.Position=px(0,letter:GetAttribute("rest")-26-i*9)
        glide(letter,0.3+i*0.07,{Position=px(0,letter:GetAttribute("rest"))},Enum.EasingStyle.Back)
    end
end

-- Pointer drags are shared: one owner at a time, released anywhere.
local dragging=nil
local function pointer(input)
    return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
end
listen(UIS.InputChanged,function(input)
    if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then dragging(input.Position) end
end)
listen(UIS.InputEnded,function(input) if pointer(input) then dragging=nil end end)
local handle=hit(sleeve,0,0,W,H)
handle.Modal=true
listen(handle.InputBegan,function(input)
    if not pointer(input) then return end
    local from,at=input.Position,root.Position
    dragging=function(p)
        root.Position=dim(0.5,at.X.Offset+p.X-from.X,0.5,at.Y.Offset+p.Y-from.Y)
    end
end)

-- Title lettering sits off the baseline on purpose.
ui.letters={}
local word=rect(sleeve,26,4,200,140)
make("UIListLayout",word,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,1),SortOrder=Enum.SortOrder.LayoutOrder})
for i,item in ipairs({{"T",4},{"E",-8},{"M",12},{"P",-3},{"O",8}}) do
    local slot=rect(word,0,0,0,140)
    slot.LayoutOrder=i
    slot.AutomaticSize=Enum.AutomaticSize.X
    local letter=label(slot,item[1],0,item[2],0,126,104,i==3 and "hot" or "ink",poster)
    letter.TextTruncate=Enum.TextTruncate.None
    letter.AutomaticSize=Enum.AutomaticSize.X
    letter:SetAttribute("rest",item[2])
    ui.letters[i]=letter
end
label(sleeve,Players.LocalPlayer.DisplayName.." plays Jazz Band Simulator",28,124,190,18,14,"soft")

local pages,tabs={},{}
local marker=rect(sleeve,0,169,18,20,"hot")
local function open(name)
    for id,page in pairs(pages) do page.Visible=id==name end
    for id,tab in pairs(tabs) do
        tint(tab.text,"TextColor3",id==name and "hot" or "ink")
        if id==name then glide(marker,0.25,{Position=px(0,tab.y+8)}) end
    end
end
for i,name in ipairs({"Play","Timing","Look","Keys"}) do
    local y=158+(i-1)*34
    pages[name]=rect(sleeve,246,24,370,360)
    tabs[name]={y=y,text=label(sleeve,name,28,y,160,34,27,"ink",medium)}
    hit(sleeve,0,y,214,34,function() open(name) end)
end
rect(sleeve,28,312,186,1,"soft")
ui.status=label(sleeve,"Stopped",28,317,186,30,23,"ink",medium)
ui.chair=label(sleeve,"",28,345,186,18,15,"soft")
ui.detail=label(sleeve,"",28,363,190,18,14,"hot")

-- Controls
local function button(parent,text,x,y,w,fn)
    local o=rect(parent,x,y,w,30)
    local edge=tint(make("UIStroke",o,{Thickness=1}),"Color","ink")
    local txt=label(o,text,0,-1,w,30,17,"ink",medium,C)
    local b=hit(o,0,0,w,30,fn)
    listen(b.MouseEnter,function()
        o.BackgroundTransparency=0
        tint(o,"BackgroundColor3","ink") tint(txt,"TextColor3","bg")
    end)
    listen(b.MouseLeave,function() o.BackgroundTransparency=1 tint(txt,"TextColor3","ink") end)
    return {box=o,text=txt,edge=edge}
end
local function row(parent,y,name,about)
    label(parent,name,0,y+5,250,24,19,"ink",medium)
    label(parent,about,0,y+27,262,18,14,"soft")
    local rule=rect(parent,0,y+53,370,1,"ink")
    rule.BackgroundTransparency=0.72
end
-- Two printed words with a block that slides between them.
local function pick(parent,x,y,w,words,fn)
    local o=rect(parent,x,y,w*2,28,"deep")
    local block=rect(o,0,0,w,28,"hot")
    local texts={}
    for i,s in ipairs(words) do
        texts[i]=label(o,s,(i-1)*w,-1,w,28,17,"ink",medium,C)
        texts[i].ZIndex=2
    end
    local self={value=1}
    function self:Set(i,silent)
        self.value=i
        glide(block,0.18,{Position=px((i-1)*w,0)})
        for n,txt in ipairs(texts) do tint(txt,"TextColor3",n==i and "on" or "ink") end
        if not silent then fn(i) touched() end
    end
    hit(o,0,0,w*2,28,function() self:Set(3-self.value) end).ZIndex=3
    self:Set(1,true)
    return self
end
local function switch(parent,y,name,about,default,fn)
    row(parent,y,name,about)
    local inner=pick(parent,270,y+12,50,{"Off","On"},function(i) fn(i==2) end)
    local self={}
    function self:Get() return inner.value==2 end
    function self:Set(v,silent) inner:Set(v and 2 or 1,silent) end
    self:Set(default,true)
    return self
end
-- A ruler with a needle, and single steps at the ends for fine work.
local function ruler(parent,y,o)
    label(parent,o.name,0,y,180,26,19,"ink",medium)
    label(parent,o.about,0,y+23,250,18,14,"soft")
    local value=label(parent,"",234,y,76,30,24,"hot",medium,R)
    local wide=362
    local scale=rect(parent,4,y+46,wide,34)
    for i=0,o.marks do
        local major=i%o.major==0
        local x=math.floor(i*wide/o.marks+0.5)
        local tick=rect(scale,x,major and 2 or 8,1,major and 14 or 8,"ink")
        tick.BackgroundTransparency=major and 0 or 0.45
        if major then label(scale,tostring(o.min+(o.max-o.min)*i/o.marks),x-20,17,40,14,12,"soft",body,C) end
    end
    local needle=rect(scale,0,-3,5,22,"hot")
    needle.AnchorPoint=Vector2.new(0.5,0)
    local self={value=o.default}
    function self:Get() return self.value end
    function self:Set(n,silent)
        n=math.clamp(math.floor(n+0.5),o.min,o.max)
        self.value=n
        value.Text=(o.signed and n>0 and "+" or "")..n.." ms"
        needle.Position=px((n-o.min)/(o.max-o.min)*wide,-3)
        if not silent then o.fn(n) touched() end
    end
    local function follow(p)
        self:Set(o.min+(p.X-scale.AbsolutePosition.X)/scale.AbsoluteSize.X*(o.max-o.min))
    end
    listen(hit(scale,-4,-6,wide+8,38).InputBegan,function(input)
        if not pointer(input) then return end
        dragging=follow
        follow(input.Position)
    end)
    for i,step in ipairs({-1,1}) do
        local b=rect(parent,290+i*28,y+3,24,24,"deep")
        label(b,step<0 and "−" or "+",0,-1,24,24,19,"ink",medium,C)
        hit(b,0,0,24,24,function() self:Set(self.value+step) end)
    end
    self:Set(o.default,true)
    return self
end

-- Play
local stage=pages.Play
local lead=rect(stage,0,0,370,104,"deep")
local leadName=label(lead,"Autoplay",18,13,220,52,46,"ink",poster)
local leadNote=label(lead,"",19,66,230,20,15,"ink")
local leadKey=rect(lead,290,33,62,38)
local leadEdge=tint(make("UIStroke",leadKey,{Thickness=2}),"Color","ink")
local leadKeyText=label(leadKey,"",0,-1,62,38,21,"ink",medium,C)
ui.play={value=false}
function ui.play:Get() return self.value end
function ui.play:Set(v,silent)
    self.value=v
    local role=v and "on" or "ink"
    tint(lead,"BackgroundColor3",v and "hot" or "deep")
    tint(leadName,"TextColor3",role) tint(leadNote,"TextColor3",role)
    tint(leadKeyText,"TextColor3",role) tint(leadEdge,"Color",role)
    leadNote.Text=v and "On. Keys follow the highway." or "Off. Press the key or click here."
    if silent or stopped then return end
    -- Play is never saved, so a new launch always starts off.
    if not v then
        on=false
        pause()
        setStatus("OFF",keyName(playKey).." starts autoplay")
        return
    end
    if not connectKeyboard() then fault("Virtual keyboard not available") return end
    on=true
    layoutAt=0
    setStatus("READY","Waiting for the note highway")
end
hit(lead,0,0,370,104,function() ui.play:Set(not ui.play.value) end)
ui.hold=switch(stage,114,"Hold notes","Keep the key down until the trail ends",true,function(v) doHolds=v end)
ui.flick=switch(stage,170,"Flick targets","Tap the marker a flick lands on",true,function(v) doFlicks=v end)
for i,item in ipairs({{"hits","Key presses"},{"holds","Holds"},{"late","Skipped"}}) do
    local x=({0,124,206})[i]
    ui[item[1]]=label(stage,"0",x,238,110,48,42,"ink",poster)
    label(stage,item[2],x+1,287,110,18,14,"soft")
end
button(stage,"Reset",290,256,80,function() hits,holds,late=0,0,0 paintAt=0 end)
label(stage,"Skipped notes passed the line before they could be played.",0,339,370,18,14,"soft")

-- Timing
local clock=pages.Timing
ui.lead=ruler(clock,0,{name="Input lead",about="Right plays earlier, left plays later",min=-90,max=90,default=0,
    marks=36,major=6,signed=true,fn=function(n) offset=n end})
ui.length=ruler(clock,94,{name="Tap length",about="How long a short note is held",min=12,max=60,default=28,
    marks=24,major=6,fn=function(n) tapMs=n end})
ui.tail=ruler(clock,188,{name="Hold release delay",about="Extra time after a trail ends",min=0,max=70,default=0,
    marks=35,major=5,fn=function(n) releaseMs=n end})
label(clock,"Game keeps saying Late? Add 5 ms of lead.",0,306,260,18,14,"soft")
label(clock,"Early? Take 5 ms away.",0,324,260,18,14,"soft")
button(clock,"Reset timing",262,310,108,function() ui.lead:Set(0) ui.length:Set(28) ui.tail:Set(0) end)

-- Look
local look=pages.Look
label(look,"Sleeve colour",0,0,200,26,19,"ink",medium)
local frames={}
ui.press={}
function ui.press:Get() return press end
function ui.press:Set(name,silent)
    if not pressings[name] then return end
    press=name
    for id,f in pairs(frames) do f.Transparency=id==name and 0 or 1 end
    reprint()
    if not silent then touched() end
end
for i,name in ipairs({"Blue","Cherry","Bottle","Black"}) do
    local x=(i-1)*94
    local p=pressings[name]
    local mini=make("Frame",look,{Position=px(x+2,36),Size=px(84,84),BackgroundColor3=p.bg,BorderSizePixel=0,ClipsDescendants=true})
    local dot=make("Frame",mini,{Position=px(40,36),Size=px(66,66),BackgroundColor3=black,BorderSizePixel=0})
    make("UICorner",dot,{CornerRadius=UDim.new(0.5,0)})
    local eye=make("Frame",dot,{Position=px(21,21),Size=px(24,24),BackgroundColor3=p.hot,BorderSizePixel=0})
    make("UICorner",eye,{CornerRadius=UDim.new(0.5,0)})
    make("TextLabel",mini,{Position=px(8,0),Size=px(60,34),BackgroundTransparency=1,Text="T",TextSize=34,
        FontFace=poster,TextColor3=p.ink,TextXAlignment=L})
    frames[name]=tint(make("UIStroke",mini,{Thickness=2,Transparency=1}),"Color","ink")
    label(look,name,x+2,124,84,20,15,"ink",body)
    hit(look,x,34,88,112,function() ui.press:Set(name) end)
end
ui.panel=switch(look,160,"Live monitor","Score and lanes beside the highway",true,function(v) showPanel=v dock() end)
row(look,214,"Monitor side","Which side of the highway it sits on")
ui.side=pick(look,250,226,60,{"Left","Right"},function(i) rightSide=i==2 dock() end)

-- Keys
local board=pages.Keys
local capture=nil
local binds={}
local function bind(y,id,name,about,get,put)
    row(board,y,name,about)
    local b
    b=button(board,keyName(get()),270,y+11,100,function()
        if capture then capture:show() end
        if capture==binds[id] then capture=nil return end
        capture=binds[id]
        b.text.Text="Press a key"
    end)
    binds[id]={get=get,show=function() b.text.Text=keyName(get()) end}
    binds[id].put=function(code)
        put(code)
        leadKeyText.Text=keyName(playKey)
        if not on and status~="ERROR" then setStatus("OFF",keyName(playKey).." starts autoplay") end
        binds[id]:show()
    end
end
bind(0,"play","Autoplay","Starts and stops playing",function() return playKey end,function(c) playKey=c end)
bind(54,"menu","Menu","Shows and hides this sleeve",function() return menuKey end,function(c) menuKey=c end)
row(board,108,"Unload","The End key does the same")
button(board,"Unload",270,119,100,function() stop(false) end)
ui.background=switch(board,162,"Play in background","Keep going while another window is in front",true,function(v)
    background=v
    if not v and not focused then pause() end
end)
label(board,"Tempo still pauses while you type in chat, open the Roblox menu",0,234,370,18,14,"soft")
label(board,"or the game asks if you are still there.",0,252,370,18,14,"soft")
listen(UIS.InputBegan,function(input)
    local code=input.KeyCode
    if input.UserInputType~=Enum.UserInputType.Keyboard or UIS:GetFocusedTextBox() then return end
    if code==Enum.KeyCode.End then stop(false) return end
    if capture then
        if held[code] then return end
        local other=capture==binds.play and menuKey or playKey
        if code~=other and code~=Enum.KeyCode.Escape and not keys[code] then capture.put(code) touched() end
        capture:show()
        capture=nil
    elseif code==playKey then ui.play:Set(not ui.play.value)
    elseif code==menuKey then win:Toggle() end
end)
listen(hit(jacket,0,0,CARD_W,144).Activated,function() win:Toggle(true) end)

function settings()
    return {lead=offset,tap=tapMs,tail=releaseMs,hold=doHolds,flick=doFlicks,panel=showPanel,
        right=rightSide,background=background,press=press,playKey=playKey.Name,menuKey=menuKey.Name}
end
function win:LoadConfig()
    if type(readfile)~="function" then return false end
    local ok,s=pcall(function() return Http:JSONDecode(readfile("DazzTempo/settings.json")) end)
    if not ok or type(s)~="table" then return false end
    for control,v in pairs({[ui.lead]=s.lead,[ui.length]=s.tap,[ui.tail]=s.tail}) do
        if type(v)=="number" then control:Set(v) end
    end
    for control,v in pairs({[ui.hold]=s.hold,[ui.flick]=s.flick,[ui.panel]=s.panel,[ui.background]=s.background}) do
        if type(v)=="boolean" then control:Set(v) end
    end
    if type(s.right)=="boolean" then ui.side:Set(s.right and 2 or 1) end
    ui.press:Set(s.press,true)
    for id,name in pairs({play=s.playKey,menu=s.menuKey}) do
        pcall(function() binds[id].put(Enum.KeyCode[name]) end)
    end
    dirty=nil
    return true
end

-- The platter takes a moment to reach speed and to run down.
local platter=0
local function turn(dt)
    platter+=((live and 200 or 0)-platter)*math.min(1,dt*2.4)
    if platter>0.5 then
        single.paper.Rotation=(single.paper.Rotation+platter*dt)%360
        if win._shown then record.paper.Rotation=single.paper.Rotation end
    end
    if dirty and t>=dirty then win:SaveConfig() end
end
local errors=0
listen(Run.PreRender,function(dt)
    local ok,err=pcall(tick,dt)
    if ok then
        errors=0
        if not stopped then turn(dt) end
        return
    end
    errors+=1
    pause()
    if errors==1 then warn("[SN] Tempo: "..tostring(err)) end
    if errors>=4 then fault("Track changed. Reopen Tempo.") end
end)
listen(screen:GetPropertyChangedSignal("AbsoluteSize"),function() zoom.Scale=fit() dock() end)
leadKeyText.Text=keyName(playKey)
ui.play:Set(false,true)
ui.press:Set(press,true)
win:LoadConfig()
setStatus("OFF",keyName(playKey).." starts autoplay")
open("Play")
dock()
win:Toggle(true)
paint()
end

-- ============================================================
-- PART 2: KEY SCREEN (copy link, paste key, check)
-- ============================================================
-- DAZZ  /  TEMPO     Key
local SCRIPT_ID="t6jecdnred43ki1y"
local KEY_LINK="https://scriptnow.net/k/t6jecdnred43ki1y"
if game.PlaceId ~= 115705328300641 then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{Title="Dazz Tempo",Text="Open Jazz Band Simulator first."})
    end)
    return
end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Http=game:GetService("HttpService")
local gui=Players.LocalPlayer:WaitForChild("PlayerGui")
local env=type(getgenv)=="function" and getgenv() or {}
local old=gui:FindFirstChild("DazzTempoKey")
if old then old:Destroy() end
local rgb,px,dim=Color3.fromRGB,UDim2.fromOffset,UDim2.new
local links={}
local paintAt=0
local function listen(signal,fn)
    table.insert(links,signal:Connect(fn))
end

-- Printing. Each pressing is two inks on a coloured sleeve; everything is tinted by role.
local pressings={
    Blue={bg=rgb(29,62,158),deep=rgb(17,38,104),ink=rgb(244,241,232),hot=rgb(255,196,44)},
    Cherry={bg=rgb(170,35,30),deep=rgb(108,18,18),ink=rgb(251,241,230),hot=rgb(250,186,198)},
    Bottle={bg=rgb(14,82,65),deep=rgb(7,50,40),ink=rgb(240,241,226),hot=rgb(255,152,96)},
    Black={bg=rgb(23,23,25),deep=rgb(46,46,51),ink=rgb(238,236,230),hot=rgb(238,82,56)}
}
local black=rgb(14,14,16)
local press="Blue"
local tinted={}
local function ink(role)
    local p=pressings[press]
    if role=="soft" then return p.ink:Lerp(p.bg,0.26) end
    return p[role] or black
end
local function tint(o,prop,role)
    tinted[o]=tinted[o] or {}
    tinted[o][prop]=role
    o[prop]=ink(role)
    return o
end
local function reprint()
    for o,props in pairs(tinted) do
        for prop,role in pairs(props) do o[prop]=ink(role) end
    end
    paintAt=0
end
local poster=Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Bold)
local medium=Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Medium)
local body=Font.new("rbxasset://fonts/families/RobotoCondensed.json",Enum.FontWeight.Regular)
local L,C,R=Enum.TextXAlignment.Left,Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function make(class,parent,fields)
    local o=Instance.new(class)
    for k,v in pairs(fields) do o[k]=v end
    o.Parent=parent
    return o
end
local function rect(parent,x,y,w,h,role,r)
    local o=make("Frame",parent,{Position=px(x,y),Size=px(w,h),BorderSizePixel=0})
    if role then tint(o,"BackgroundColor3",role) else o.BackgroundTransparency=1 end
    if r then make("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
    return o
end
local function label(parent,text,x,y,w,h,size,role,face,align)
    return tint(make("TextLabel",parent,{Position=px(x,y),Size=px(w,h),BackgroundTransparency=1,
        Text=text,TextSize=size,FontFace=face or body,TextXAlignment=align or L,
        TextTruncate=Enum.TextTruncate.AtEnd}),"TextColor3",role)
end
local function hit(parent,x,y,w,h,fn)
    local o=make("TextButton",parent,{Position=px(x,y),Size=px(w,h),BackgroundTransparency=1,
        Text="",AutoButtonColor=false,BorderSizePixel=0})
    if fn then listen(o.Activated,fn) end
    return o
end
local function glide(o,time,props,style)
    Tween:Create(o,TweenInfo.new(time,style or Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props):Play()
end

-- The sheen and grooves stay still while the paper label turns, like light on a real record.
local function vinyl(parent,d)
    local disc=make("Frame",parent,{AnchorPoint=Vector2.new(0.5,0.5),Size=px(d,d),
        BackgroundColor3=rgb(255,255,255),BorderSizePixel=0})
    make("UICorner",disc,{CornerRadius=UDim.new(0.5,0)})
    local a,b=rgb(13,13,15),rgb(62,62,69)
    make("UIGradient",disc,{Rotation=38,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(0.36,a),ColorSequenceKeypoint.new(0.5,b),
        ColorSequenceKeypoint.new(0.64,a),ColorSequenceKeypoint.new(1,a)})})
    for _,size in ipairs({0.95,0.87,0.8,0.71,0.64,0.55,0.48}) do
        local groove=make("Frame",disc,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
            Size=dim(size,0,size,0),BackgroundTransparency=1})
        make("UICorner",groove,{CornerRadius=UDim.new(0.5,0)})
        make("UIStroke",groove,{Thickness=1,Color=black,Transparency=0.25})
    end
    local paper=tint(make("Frame",disc,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
        Size=dim(0.37,0,0.37,0),BorderSizePixel=0}),"BackgroundColor3","hot")
    make("UICorner",paper,{CornerRadius=UDim.new(0.5,0)})
    local n=d*0.37
    local name=label(paper,"TEMPO",0,n*0.1,n,n*0.26,n*0.25,"on",poster,C)
    local part=label(paper,"",n*0.12,n*0.66,n*0.76,n*0.18,n*0.14,"on",body,C)
    local hole=make("Frame",paper,{AnchorPoint=Vector2.new(0.5,0.5),Position=dim(0.5,0,0.5,0),
        Size=dim(0.09,0,0.09,0),BackgroundColor3=black,BorderSizePixel=0})
    make("UICorner",hole,{CornerRadius=UDim.new(0.5,0)})
    return {disc=disc,paper=paper,part=part,name=name}
end

-- Key sleeve: copy the link, paste the key, and scriptnow delivers Tempo.
local W,H=640,312
local api,busy,closed=nil,false,false
local screen=make("ScreenGui",gui,{Name="DazzTempoKey",ResetOnSpawn=false,DisplayOrder=70,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local root=rect(screen,0,0,W,H)
root.AnchorPoint=Vector2.new(0.5,0.5)
root.Position=dim(0.5,0,0.5,0)
local zoom=make("UIScale",root,{Scale=1})
local function fit()
    local s=screen.AbsoluteSize
    return math.clamp(math.min(s.X/1180,s.Y/620),0.55,1.2)
end
local record=vinyl(root,290)
record.disc.Position=px(513,156)
record.part.Text="Locked"
local sleeve=rect(root,0,0,W,H,"bg",2)
sleeve.ZIndex=2
rect(sleeve,0,0,7,H,"deep")
local function close()
    if closed then return end
    closed=true
    for _,link in ipairs(links) do link:Disconnect() end
    screen:Destroy()
end

local dragging=nil
local handle=hit(sleeve,0,0,W,H)
handle.Modal=true
listen(handle.InputBegan,function(input)
    if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
    dragging={from=input.Position,at=root.Position}
end)
listen(UIS.InputChanged,function(input)
    if not dragging or (input.UserInputType~=Enum.UserInputType.MouseMovement and input.UserInputType~=Enum.UserInputType.Touch) then return end
    local from,at=dragging.from,dragging.at
    root.Position=dim(0.5,at.X.Offset+input.Position.X-from.X,0.5,at.Y.Offset+input.Position.Y-from.Y)
end)
listen(UIS.InputEnded,function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=nil end
end)

local word=rect(sleeve,26,4,200,140)
make("UIListLayout",word,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,1),SortOrder=Enum.SortOrder.LayoutOrder})
for i,item in ipairs({{"T",4},{"E",-8},{"M",12},{"P",-3},{"O",8}}) do
    local slot=rect(word,0,0,0,140)
    slot.LayoutOrder=i
    slot.AutomaticSize=Enum.AutomaticSize.X
    local letter=label(slot,item[1],0,item[2]-35,0,126,104,i==3 and "hot" or "ink",poster)
    letter.TextTruncate=Enum.TextTruncate.None
    letter.AutomaticSize=Enum.AutomaticSize.X
    glide(letter,0.3+i*0.07,{Position=px(0,item[2])},Enum.EasingStyle.Back)
end
label(sleeve,Players.LocalPlayer.DisplayName.." plays Jazz Band Simulator",28,124,190,18,14,"soft")
rect(sleeve,28,222,186,1,"soft")
local state=label(sleeve,"Locked",28,227,186,30,23,"ink",medium)
local detail=label(sleeve,"Needs a key to play",28,256,186,18,15,"soft")

local function button(parent,text,x,y,w,h,filled,fn)
    local o=rect(parent,x,y,w,h,filled and "hot" or "bg")
    if not filled then tint(make("UIStroke",o,{Thickness=1}),"Color","ink") end
    local txt=label(o,text,0,-1,w,h,filled and 20 or 16,filled and "on" or "ink",medium,C)
    local b=hit(o,0,0,w,h,fn)
    listen(b.MouseEnter,function() tint(o,"BackgroundColor3","ink") tint(txt,"TextColor3","bg") end)
    listen(b.MouseLeave,function()
        tint(o,"BackgroundColor3",filled and "hot" or "bg") tint(txt,"TextColor3",filled and "on" or "ink")
    end)
    return txt
end
local function field(parent,x,y,w,h,role,fields)
    local well=rect(parent,x,y,w,h,role)
    local props={Position=px(12,0),Size=px(w-24,h),BackgroundTransparency=1,FontFace=body,
        TextXAlignment=L,ClearTextOnFocus=false,ClipsDescendants=true}
    for k,v in pairs(fields) do props[k]=v end
    local box=tint(make("TextBox",well,props),"TextColor3","ink")
    tint(box,"PlaceholderColor3","soft")
    return box,well
end

-- First the link. It stays selectable for executors that can't copy.
local get=rect(sleeve,246,24,370,122,"deep")
label(get,"Get your free key",18,10,330,32,25,"ink",medium)
label(get,"Finish the steps in your browser. A key lasts 24 hours.",18,42,334,18,15,"soft")
local link=field(get,18,72,220,34,"bg",{Text=KEY_LINK:gsub("^https://",""),TextSize=14,TextEditable=false})
local note,copyText
copyText=button(get,"Copy link",248,72,104,34,true,function()
    if KEY_LINK=="" then note.Text="The key page isn't online yet." return end
    if type(setclipboard)=="function" and pcall(setclipboard,KEY_LINK) then
        copyText.Text="Copied"
        note.Text="Link copied. Open it in your browser, then paste your key here."
        task.delay(2,function() if not closed then copyText.Text="Copy link" end end)
    else
        link.Text=KEY_LINK
        note.Text="Your executor can't copy. Select the link above and press Ctrl+C."
    end
end)

-- Then the key.
label(sleeve,"Paste your key",246,158,250,26,19,"ink",medium)
local box,well=field(sleeve,246,188,258,44,"deep",{Text="",PlaceholderText="SN-",TextSize=17})
local edge=tint(make("UIStroke",well,{Thickness=1.5,Transparency=1}),"Color","hot")
note=label(sleeve,"",246,238,370,20,15,"hot")
button(sleeve,"Close",546,268,70,26,false,close)

local KEY_FILE="DazzTempo/key.txt"
local function remember(key)
    if type(writefile)~="function" then return end
    pcall(function()
        if type(makefolder)=="function" and not (type(isfolder)=="function" and isfolder("DazzTempo")) then makefolder("DazzTempo") end
        writefile(KEY_FILE,key)
    end)
end
local words={
    KEY_INCORRECT="That key isn't right. Copy all of it, starting with SN-.",
    KEY_EXPIRED="This key ran out. Copy the link to get a new one.",
    KEY_HWID_LOCKED="This key is tied to another device. Reset it on the key page.",
    INVALID_EXECUTOR="Your executor can't make web requests, so Tempo can't load."
}
local function refuse(text)
    busy=false
    state.Text,detail.Text="Locked","Needs a key to play"
    note.Text=text
end
local function check(saved)
    if busy or closed then return end
    -- The key page also offers a whole script line; take just the key out of it.
    local key=box.Text:match("SN%-[%w%-]+") or box.Text:gsub("[%s\"']+","")
    if key=="" then note.Text="Paste your key first, or copy the link to get one." return end
    if SCRIPT_ID=="" then note.Text="This copy of Tempo isn't connected to scriptnow yet." return end
    busy=true
    box.Text=key
    state.Text,detail.Text="Checking",saved and "Using your saved key" or "Asking scriptnow"
    note.Text=""
    task.spawn(function()
        local ok,answer=pcall(function()
            api=api or loadstring(game:HttpGet("https://scriptnow.net/s/sdk"))()
            api.script_id=SCRIPT_ID
            return api.check_key(key)
        end)
        if closed then return end
        if not ok or type(answer)~="table" then refuse("Couldn't reach scriptnow. Try again in a moment.") return end
        if answer.code~="KEY_VALID" then
            if saved and answer.code=="KEY_EXPIRED" then box.Text="" end
            refuse(words[answer.code] or tostring(answer.message or "That key didn't work."))
            return
        end
        remember(key)
        local left=api.time_text()
        state.Text,detail.Text="Unlocked",left=="Forever" and "Never runs out" or left.." left"
        record.part.Text="Unlocked"
        glide(record.disc,0.8,{Position=px(590,156)})
        task.wait(1.4)
        if closed then return end
        script_key=key
        env.script_key=key
        if pcall(startTempo) then close() return end
        refuse("Your key is fine, but Tempo didn't load. Press Play again.")
    end)
end
button(sleeve,"Play",514,188,102,44,true,function() check() end)
listen(box.Focused,function() edge.Transparency=0 end)
listen(box.FocusLost,function(enter) edge.Transparency=1 if enter then check() end end)

listen(screen:GetPropertyChangedSignal("AbsoluteSize"),function() zoom.Scale=fit() end)
zoom.Scale=fit()
if type(readfile)=="function" then
    pcall(function()
        local s=Http:JSONDecode(readfile("DazzTempo/settings.json"))
        if pressings[s.press] then press=s.press reprint() end
    end)
    local ok,key=pcall(readfile,KEY_FILE)
    if ok and type(key)=="string" and key~="" then
        box.Text=key
        check(true)
    end
end