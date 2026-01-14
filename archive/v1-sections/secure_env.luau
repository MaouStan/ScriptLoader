------------- Replicated First -------------

if not ReplicatedFirst_lc then
    -- Clipboard function
    GG.setc = setclipboard or toclipboard or function(...) return warn(...) end;

    -- Function introspection & cloning
    GG.getinfo = getinfo or debug.getinfo;
    GG.clonefunction = clonefunction or clonefunc;
    GG.cloneref = cloneref or clonereference;

    -- Validate executor functions
    if not getinfo then
        return game:GetService("Players").LocalPlayer:Kick("Your executor doesn't have getinfo.");
    end;
    if clonefunction and getinfo(clonefunction).what == "Lua" then
        GG.clonefunction = function(...) return ... end;
    end;
    if cloneref and getinfo(cloneref).what == "Lua" then
        GG.cloneref = function(...) return ... end;
    end;

    -- Base64 encoding/decoding
    GG.base64encode = base64encode or (crypt and crypt.base64encode);
    GG.base64decode = base64decode or (crypt and crypt.base64decode);

    -- Core service getter
    GG.GetService = clonefunction(game.GetService);

    -- Clone core functions
    GG.getinfo = (getinfo and clonefunction(getinfo)) or (debug.getinfo and clonefunction(debug.getinfo));
    GG.pcall = clonefunction(pcall);

    -- Global library references
    GG.tble = table;
    GG.tk = task;
    GG.str = string;
    GG.mmaths = math;
    GG.Col3 = Color3;
    GG.BCol = BrickColor;
    GG.Reg3 = Region3;
    GG.Instance = Instance;
    GG.UDim2 = UDim2;
    GG.Font = Font;
    GG.coru = coroutine;
    GG.bff = buffer;

    -- Secure Environment: Debug functions & global aliases
    GG.SecureEnv = {
        -- Debug library
        dumpheap = dumpheap or debug.dumpheap;
        getconstants = getconstants or debug.getconstants;
        getproto = getproto or debug.getproto;
        setmemorycategory = setmemorycategory or debug.setmemorycategory;
        profilebegin = profilebegin or debug.profilebegin;
        loadmodule = loadmodule or debug.loadmodule;
        traceback = traceback or debug.traceback;
        getinfo = getinfo or debug.getinfo;
        getstack = getstack or debug.getstack;
        isvalidlevel = isvalidlevel or debug.isvalidlevel;
        getupvalues = getupvalues or debug.getupvalues;
        getconstant = getconstant or debug.getconstant;
        getfenv = getfenv or debug.getfenv;
        getupvalue = getupvalue or debug.getupvalue;
        getmemorycategory = getmemorycategory or debug.getmemorycategory;
        resetmemorycategory = resetmemorycategory or debug.resetmemorycategory;
        getprotos = getprotos or debug.getprotos;
        dumpcodesize = dumpcodesize or debug.dumpcodesize;
        setstack = setstack or debug.setstack;
        profileend = profileend or debug.profileend;
        dumprefs = dumprefs or debug.dumprefs;
        validlevel = validlevel or debug.validlevel;
        setupvalue = setupvalue or debug.setupvalue;
        setconstant = setconstant or debug.setconstant;
        getregistry = getregistry or debug.getregistry;
        info = info or debug.info;

        -- Legacy wait functions
        wait = wait;
        delay = delay;
        spawn = spawn;
        tick = tick;

        -- Type conversions
        tostring = tostring;
        tos = tostring;
        tonumber = tonumber;
        ton = tonumber;

        -- Table functions
        tablein = tble.insert;
        tablecl = tble.clear;
        tablef = tble.find;
        tsort = tble.sort;
        tconcat = tble.concat;
        tunpack = tble.unpack;
        tabler = tble.remove;
        tEach = tble.foreach;

        -- Random
        RNew = Random.new;

        -- Task functions
        twait = tk.wait;
        tdefer = tk.tdefer;
        tspawn = tk.spawn;
        tcancel = tk.cancel;
        tdelay = task.delay;
        tdesyn = tk.desynchronize;
        tsyn = tk.synchronize;

        -- String functions
        strgsub = str.gsub;
        strsub = str.sub;
        strfind = str.find;
        strlen = str.len;
        strchar = str.char;
        strbyte = str.byte;
        strsplit = str.split;
        strmatch = str.match;
        strgmatch = str.gmatch;
        strupper = str.upper;
        strlower = str.lower;
        strformat = str.format;
        strpack = str.pack;
        strpacksize = str.packsize;
        strreverse = str.reverse;
        strunpack = str.unpack;
        strrep = str.rep;

        -- Math functions
        mlog = mmaths.log;
        mldexp = mmaths.ldexp;
        mdeg = mmaths.deg;
        mcosh = mmaths.cosh;
        mround = mmaths.round;
        mrandom = mmaths.random;
        mfrexp = mmaths.frexp;
        mtanh = mmaths.tanh;
        mfloor = mmaths.floor;
        mmax = mmaths.max;
        msqrt = mmaths.sqrt;
        mmodf = mmaths.modf;
        mhuge = mmaths.huge;
        mpow = mmaths.pow;
        macos = mmaths.acos;
        mtan = mmaths.tan;
        mcos = mmaths.cos;
        mpi = mmaths.pi;
        matan = mmaths.atan;
        mmap = mmaths.map;
        msign = mmaths.sign;
        mceil = mmaths.ceil;
        mclamp = mmaths.clamp;
        mnoise = mmaths.noise;
        mabs = mmaths.abs;
        mexp = mmaths.exp;
        msinh = mmaths.sinh;
        masin = mmaths.asin;
        mmin = mmaths.min;
        mrandomseed = mmaths.randomseed;
        mfmod = mmaths.fmod;
        mrad = mmaths.rad;
        matan2 = mmaths.atan2;
        mlog10 = mmaths.log10;
        msin = mmaths.sin;
        mlerp = mmaths.lerp;

        -- Color3 functions
        fromRGB = Color3.fromRGB;
        fromHex = Col3.fromHex;
        fromHSV = Col3.fromHSV;
        toHSV = Col3.toHSV;
        Col3new = Col3.new;

        -- BrickColor
        BCol = BrickColor;
        BBlue = BCol.Blue;
        BWhite = BCol.White;
        BYellow = BCol.Yellow;
        BRed = BCol.Red;
        BGray = BCol.Gray;
        Bpalette = BCol.palette;
        BNew = BCol.New;
        BBlack = BCol.Black;
        BGreen = BCol.Green;
        BRandom = BCol.Random;
        BDarkGray = BCol.DarkGray;
        Brandom = BCol.random;
        Bnew = BCol.new;

        -- Font
        FfromId = Font.fromId;
        FfromEnum = Font.fromEnum;
        FfromName = Font.fromName;
        Fnew = Font.new;

        -- Region3
        Regnew = Reg3.new;

        -- TweenInfo
        TwInfo = TweenInfo.new;

        -- Rect
        Rectn = Rect.new;

        -- Vector & CFrame
        Vec3 = Vector3.new;
        Vec2 = Vector2.new;
        CF = CFrame.new;
        CFAg = CFrame.Angles;
        CFLook = CFrame.lookAt;
        CFMat = CFrame.fromMatrix;

        -- Iterators
        pir = pairs;
        ipir = ipairs;
        ipairs = ipairs;
        next = next;

        -- Pcall variants
        pcal = pcall;
        xpcal = xpcall;
        ypcal = ypcall;

        -- Instance
        Instancen = Instance.new;
        fromExisting = Instance.fromExisting;

        -- UDim2
        Dim2 = UDim2.new;
        Dim2Off = UDim2.fromOffset;
        Dim2Scale = UDim2.fromScale;

        -- UDim
        Dim = UDim.new;

        -- Sequences
        NSnew = NumberSequence.new;
        NSKnew = NumberSequenceKeypoint.new;
        CSnew = ColorSequence.new;
        CSKnew = ColorSequenceKeypoint.new;

        -- Buffer functions
        breadf64 = bff and bff.readf64;
        breadu32 = bff and bff.readu32;
        btostring = bff and bff.tostring;
        breadi8 = bff and bff.readi8;
        breadu16 = bff and bff.readu16;
        bcopy = bff and bff.copy;
        breadu8 = bff and bff.readu8;
        bwritebits = bff and bff.writebits;
        bwritei16 = bff and bff.writei16;
        bwriteu16 = bff and bff.writeu16;
        bfromstring = bff and bff.fromstring;
        bwritef32 = bff and bff.writef32;
        breadi32 = bff and bff.readi32;
        bfill = bff and bff.fill;
        bwriteu32 = bff and bff.writeu32;
        bwriteu8 = bff and bff.writeu8;
        bcreate = bff and bff.create;
        bwritestring = bff and bff.writestring;
        bwritei8 = bff and bff.writei8;
        breadbits = bff and bff.readbits;
        breadi16 = bff and bff.readi16;
        bwritef64 = bff and bff.writef64;
        blen = bff and bff.len;
        bwritei32 = bff and bff.writei32;
        breadstring = bff and bff.readstring;
        breadf32 = bff and bff.readf32;

        -- Hooking functions
        LowerC = hookfunction or hookfunc;
        UpperC = hookmetamethod;
        ResetC = restorefunction;

        -- OS functions
        oclock = os.clock;
        odiff = os.difftime;
        otime = os.time;
        odate = os.date;

        -- Executor-specific
        queueOT = queueonteleport or queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport) or on_teleport;
        Request = http_request or request;
    };

    -- Secure Environment Services (name strings)
    GG.SecureEnvS = {
        ProximityPromptService = "ProximityPromptService";
        VirtualInputManager = "VirtualInputManager";
        RbxAnalyticsService = "RbxAnalyticsService";
        LocalizationService = "LocalizationService";
        CollectionService = "CollectionService";
        UserInputService = "UserInputService";
        TeleportService = "TeleportService";
        TextService = "TextChatService";
        TweenService = "TweenService";
        HttpService = "HttpService";
        StarterGui = "StarterGui";
        GuiService = "GuiService";
        R  = "ReplicatedStorage";
        SoundS = "SoundService";
        TestS = "TestService";
        VU = "VirtualUser";
        H = "RunService";
        W = "Workspace";
        L = "Lighting";
        P = "Players";
        C = "CoreGui";
    };

    -- Mark as loaded
    GG.ReplicatedFirst_lc = true;
end;
