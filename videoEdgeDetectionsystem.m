function videoEdgeDetection()
    % 功能：视频边缘检测实时显示（canny算法）+ 音频播放（可选0.85倍速）
    % 作者：小编同学不搞节目效果

    clc; clear; close all;

    fprintf('=== 视频边缘检测实时显示系统（带音频速度调节） ===\n');
    fprintf('1.选择视频文件\n');
    fprintf('2.实时处理并显示边缘检测结果\n');
    fprintf('3.可选择是否开启音频播放\n');
    fprintf('4.可设置音频播放速度（0.85倍速）\n');
    fprintf('5.程序启动后自动播放\n');
    fprintf('6.按任意键暂停/继续，按ESC退出\n\n');

    %% 1.选择并读取视频文件
    fprintf('请选择视频文件...\n');
    [filename, pathname] = uigetfile(...
        {'*.mp4;*.avi;*.mov;*.mkv;*.wmv', '视频文件 (*.mp4,*.avi,*.mov,*.mkv,*.wmv)';
        '*.mp4','mp4文件(*.mp4)';
        '*.avi', 'AVI文件 (*.avi)';
        '*.*',  '所有文件 (*.*)'}, ...
        '选择视频文件');
    
    if isequal(filename, 0)
        fprintf('用户取消选择\n');
        return;
    end

    videoPath = fullfile(pathname, filename);
    fprintf('正在读取视频：%s\n', filename);

    try
        % 读取视频
        videoObj = VideoReader(videoPath);
        
        % 尝试读取音频
        fprintf('正在读取音频...\n');
        try
            [audioData, audioFs] = audioread(videoPath);
            audioAvailable = true;
            fprintf('音频读取成功，采样率：%d Hz\n', audioFs);
        catch
            audioAvailable = false;
            fprintf('警告：无法读取音频\n');
        end
    catch
        fprintf('错误：无法读取视频文件\n');
        return;
    end

    %% 2.显示视频信息
    frameRate = videoObj.FrameRate;
    numFrames = floor(videoObj.Duration * frameRate);
    width = videoObj.Width;
    height = videoObj.Height;

    fprintf('视频信息：\n');
    fprintf('  尺寸：%d x %d\n', width, height);
    fprintf('  帧率：%.2f fps\n', frameRate);
    fprintf('  总帧数：%d\n', numFrames);
    fprintf('  时长：%.2f 秒\n\n', videoObj.Duration);

    %% 3.设置边缘参数
    fprintf('设置边缘检测参数\n');
    % 使用图形对话框输入，避免命令行阻塞
    prompt = {'输入边缘检测阈值 [0.05-0.5]：'};
    dlgtitle = '参数设置';
    dims = [1 50];
    definput = {'0.2'};
    answer = inputdlg(prompt, dlgtitle, dims, definput);
    
    if isempty(answer)
        threshold = 0.2;
        fprintf('使用默认阈值：%.3f\n', threshold);
    else
        threshold = str2double(answer{1});
        if isnan(threshold) || threshold < 0.05 || threshold > 0.5
            threshold = 0.2;
            fprintf('输入无效，使用默认阈值：%.3f\n', threshold);
        else
            fprintf('边缘检测阈值：%.3f\n', threshold);
        end
    end
    fprintf('\n');

    %% 4.设置音频选项（包含0.85倍速选项）
    if audioAvailable
        % 询问用户是否开启声音和播放速度
        choice = questdlg('音频设置', '音频选项', ...
            '开启声音（正常速度）', '开启声音（0.85倍速）', '关闭声音', '开启声音（正常速度）');
        
        switch choice
            case '开启声音（正常速度）'
                enableAudio = true;
                audioSpeed = 1.0;
                speedText = '正常速度';
                fprintf('用户选择：开启声音（正常速度）\n');
                
            case '开启声音（0.85倍速）'
                enableAudio = true;
                audioSpeed = 0.85;
                speedText = '0.85倍速';
                fprintf('用户选择：开启声音（0.85倍速）\n');
                
            otherwise
                enableAudio = false;
                audioSpeed = 1.0;
                speedText = '关闭';
                fprintf('用户选择：关闭声音\n');
        end
    else
        % 音频不可用，自动关闭
        enableAudio = false;
        audioSpeed = 1.0;
        speedText = '不可用';
        fprintf('音频不可用，自动关闭声音\n');
    end
    
    % 最终确定是否启用音频
    hasAudio = audioAvailable && enableAudio;
    
    %% 5.如果需要0.85倍速，处理音频数据
    if hasAudio && audioSpeed ~= 1.0
        fprintf('正在处理音频为%.2f倍速...\n', audioSpeed);
        try
            % 使用resample函数改变音频速度
            % 0.85倍速意味着采样率变为原来的0.85倍
            newFs = round(audioFs * audioSpeed);
            
            % 确定重采样比例
            P = 85; % 新采样率分子
            Q = 100; % 原采样率分母
            
            % 对音频进行重采样
            if size(audioData, 2) == 2 % 如果是立体声
                audioDataSlow = zeros(round(size(audioData, 1) * audioSpeed), 2);
                audioDataSlow(:, 1) = resample(audioData(:, 1), P, Q);
                audioDataSlow(:, 2) = resample(audioData(:, 2), P, Q);
            else % 如果是单声道
                audioDataSlow = resample(audioData, P, Q);
            end
            
            % 更新音频数据和采样率
            audioData = audioDataSlow;
            audioFs = newFs;
            
            fprintf('音频已处理为%.2f倍速，新采样率：%d Hz\n', audioSpeed, audioFs);
            
        catch ME
            fprintf('音频处理失败，使用原始音频：%s\n', ME.message);
            audioSpeed = 1.0;
            speedText = '正常速度（处理失败）';
        end
    end
    
    %% 6.获取屏幕尺寸并计算窗口位置
    screenSize = get(0, 'ScreenSize');
    screenWidth = screenSize(3);
    screenHeight = screenSize(4);
    
    % 重新计算窗口大小，确保所有窗口都能在屏幕上显示
    winWidth = min(600, width * 0.5);
    winHeight = min(450, height * 0.5);
    
    % 计算窗口起始位置，确保三个窗口都能在屏幕上显示
    startX = 50;
    startY = 150;
    
    % 计算窗口间距
    spacing = 20;
    
    %% 7.创建三个独立的显示窗口
    fprintf('正在创建显示窗口...\n');
    
    % 窗口1：原始视频
    fprintf('创建原始视频窗口...\n');
    fig1 = figure('Name', '原始视频 - 按ESC退出', ...
        'NumberTitle', 'off', ...
        'Position', [startX, startY, winWidth, winHeight], ...
        'Resize', 'on', ...
        'Visible', 'on');
    ax1 = gca;
    im1 = imshow(zeros(height, width, 3, 'uint8'));
    title('原始视频', 'FontSize', 14, 'FontWeight', 'bold');
    axis image;
    drawnow;
    
    % 窗口2：灰度图
    fprintf('创建灰度图像窗口...\n');
    fig2 = figure('Name', '灰度图像 - 按ESC退出', ...
        'NumberTitle', 'off', ...
        'Position', [startX + winWidth + spacing, startY, winWidth, winHeight], ...
        'Resize', 'on', ...
        'Visible', 'on');
    ax2 = gca;
    im2 = imshow(zeros(height, width, 'uint8'));
    colormap(gca, 'gray');
    title('灰度图像', 'FontSize', 14, 'FontWeight', 'bold');
    axis image;
    drawnow;
    
    % 窗口3：边缘检测
    fprintf('创建边缘检测窗口...\n');
    fig3 = figure('Name', 'Canny边缘检测 - 按ESC退出', ...
        'NumberTitle', 'off', ...
        'Position', [startX + 2*(winWidth + spacing), startY, winWidth, winHeight], ...
        'Resize', 'on', ...
        'Visible', 'on');
    
    if ~isvalid(fig3)
        error('边缘检测窗口创建失败！');
    else
        fprintf('边缘检测窗口创建成功，句柄：%d\n', fig3.Number);
    end
    
    ax3 = gca;
    im3 = imshow(false(height, width));
    colormap(gca, 'gray');
    title('Canny边缘检测', 'FontSize', 14, 'FontWeight', 'bold');
    axis image;
    
    drawnow;
    fprintf('所有显示窗口创建完成！\n');
    
    %% 8.创建控制窗口
    fprintf('创建控制面板窗口...\n');
    figControl = figure('Name', '控制面板', ...
        'NumberTitle', 'off', ...
        'Position', [startX, startY - 120, 700, 120], ...
        'MenuBar', 'none', ...
        'ToolBar', 'none', ...
        'Visible', 'on');
    
    % 音频状态信息（根据用户选择显示）
    if hasAudio
        audioStatus = sprintf('音频：已开启 (%s)', speedText);
    elseif audioAvailable && ~enableAudio
        audioStatus = '音频：已关闭 ×';
    else
        audioStatus = '音频：不可用 -';
    end
    
    % 创建控制信息显示
    infoText = uicontrol('Parent', figControl, 'Style', 'text', ...
        'Position', [10, 70, 680, 30], ...
        'String', sprintf('阈值: %.3f | 帧率: %.1f fps | %s', threshold, frameRate, audioStatus), ...
        'BackgroundColor', [0.8, 0.8, 0.8], ...
        'ForegroundColor', [0, 0, 0], ...
        'FontSize', 10, ...
        'HorizontalAlignment', 'left');

    progressText = uicontrol('Parent', figControl, 'Style', 'text', ...
        'Position', [10, 40, 680, 25], ...
        'String', '正在初始化...', ...
        'BackgroundColor', [0.85, 0.85, 0.9], ...
        'ForegroundColor', [0, 0, 0], ...
        'FontSize', 9, ...
        'HorizontalAlignment', 'left');

    ctrlText = uicontrol('Parent', figControl, 'Style', 'text', ...
        'Position', [10, 10, 680, 25], ...
        'String', '控制：任意键=暂停/继续，ESC键=退出', ...
        'BackgroundColor', [0.9, 0.8, 0.7], ...
        'ForegroundColor', [0, 0, 0], ...
        'FontSize', 9, ...
        'HorizontalAlignment', 'left');
    
    drawnow;
    fprintf('控制面板窗口创建完成！\n');

    %% 9.添加使用提示
    fprintf('\n窗口使用提示：\n');
    fprintf('1. 程序启动后自动播放视频\n');
    if hasAudio
        fprintf('2. 音频已开启，播放速度：%s\n', speedText);
        if audioSpeed ~= 1.0
            fprintf('   注意：音频为%.2f倍速，视频仍为正常速度\n', audioSpeed);
            fprintf('   这可能导致音视频不同步\n');
        end
    else
        fprintf('2. 音频已关闭，仅播放视频画面\n');
    end
    fprintf('3. 按任意键：暂停/继续播放\n');
    fprintf('4. 按ESC键：退出程序\n');
    fprintf('5. 可以拖动窗口调整位置和大小\n\n');

    %% 10.变量初始化
    isPlaying = true;
    isPaused = false;
    frameCount = 0;
    audioPlayer = [];
    
    % 如果用户选择开启音频且音频存在，创建音频播放器
    if hasAudio
        try
            audioPlayer = audioplayer(audioData, audioFs);
            fprintf('音频播放器创建成功\n');
            if audioSpeed ~= 1.0
                fprintf('音频播放速度：%.2f倍\n', audioSpeed);
            end
        catch
            fprintf('警告：无法创建音频播放器，将关闭声音\n');
            hasAudio = false;
        end
    end

    %% 11.设置按键回调函数
    fprintf('设置按键回调函数...\n');
    set(fig1, 'KeyPressFcn', @keyPressCallback);
    set(fig2, 'KeyPressFcn', @keyPressCallback);
    set(fig3, 'KeyPressFcn', @keyPressCallback);
    set(figControl, 'KeyPressFcn', @keyPressCallback);
    
    % 将控制窗口置于最前面
    figure(figControl);
    drawnow;

    %% 12.自动开始播放
    fprintf('\n正在准备播放视频...\n');
    if hasAudio
        fprintf('音频已准备就绪 (%s)\n', speedText);
    end
    fprintf('视频处理中...\n');

    %% 13.手动激活所有窗口
    fprintf('激活所有窗口...\n');
    try
        figure(fig1);
        pause(0.1);
        figure(fig2);
        pause(0.1);
        figure(fig3);
        pause(0.1);
        figure(figControl);
        fprintf('所有窗口已激活！\n');
    catch
        fprintf('部分窗口激活失败，但程序将继续运行\n');
    end

    %% 14.主处理函数
    function processVideo()
        % 记录处理开始时间
        startTime = tic;
        
        % 确保视频从头开始
        if videoObj.CurrentTime > 0
            videoObj.CurrentTime = 0;
        end
        
        % 重置帧计数
        frameCount = 0;
        
        % 如果用户选择开启音频，启动音频播放
        if hasAudio && isPlaying && ~isPaused
            fprintf('启动音频播放...\n');
            play(audioPlayer);
        end
        
        % 主循环
        while isPlaying && hasFrame(videoObj)
            try
                % 检测是否暂停
                if isPaused
                    % 如果暂停且音频正在播放，暂停音频
                    if hasAudio && isplaying(audioPlayer)
                        pause(audioPlayer);
                    end
                    pause(0.1);
                    continue;
                end 

                % 读取一帧
                frame = readFrame(videoObj);
                frameCount = frameCount + 1;

                % 转化为灰度图
                grayFrame = rgb2gray(frame);

                % canny边缘检测
                edgeFrame = edge(grayFrame, 'Canny', threshold);

                % 更新显示
                try
                    set(im1, 'CData', frame);
                    set(im2, 'CData', grayFrame);
                    set(im3, 'CData', edgeFrame);
                catch ME
                    fprintf('图像更新错误：%s\n', ME.message);
                end

                % 强制刷新所有窗口
                drawnow;

                % 计算进度
                progressPercent = (frameCount / numFrames) * 100;
                
                % 计算已播放时间和预计剩余时间
                elapsedTime = toc(startTime);
                if progressPercent > 0
                    totalEstimatedTime = elapsedTime / (progressPercent/100);
                    remainingTime = totalEstimatedTime - elapsedTime;
                else
                    remainingTime = 0;
                end

                % 更新控制信息
                set(progressText, 'String', ...
                    sprintf('进度：%.1f%% | 帧：%d/%d | 已播放：%.1f秒 | 剩余：%.1f秒', ...
                        progressPercent, frameCount, numFrames, elapsedTime, remainingTime));

                % 如果音频尚未启动，现在启动
                if hasAudio && frameCount == 1 && ~isplaying(audioPlayer) && ~isPaused
                    play(audioPlayer);
                end

                % 控制播放速度
                frameTime = 1/frameRate;
                pause(frameTime * 0.8);

            catch ME
                if strcmp(ME.identifier, 'MATLAB:VideoReader:EndOfFile')
                    fprintf('视频处理完成！\n');
                    isPlaying = false;
                    set(progressText, 'String', '处理完成！按ESC退出');
                else
                    fprintf('处理错误：%s\n', ME.message);
                end
                
                % 停止音频
                if hasAudio && isplaying(audioPlayer)
                    stop(audioPlayer);
                end
                
                break;
            end
        end

        if ~hasFrame(videoObj) && isPlaying
            fprintf('视频处理完成！\n');
            isPlaying = false;

            % 更新控制信息
            set(progressText, 'String', '处理完成！按ESC退出');
            
            % 停止音频
            if hasAudio && isplaying(audioPlayer)
                stop(audioPlayer);
            end
        end
    end

    %% 15.按键回调函数
    function keyPressCallback(~, event)
        switch event.Key
            case 'escape'
                % ESC键退出，关闭所有窗口
                fprintf('程序退出\n');
                isPlaying = false;
                
                % 停止音频
                if hasAudio && isplaying(audioPlayer)
                    stop(audioPlayer);
                end
                
                close all;

            otherwise
                % 任意键暂停/继续
                if ~isPlaying
                    % 如果视频已经结束，重新开始
                    fprintf('重新开始播放视频...\n');
                    isPlaying = true;
                    isPaused = false;
                    
                    % 重置视频到开始
                    if videoObj.CurrentTime > 0
                        videoObj.CurrentTime = 0;
                    end
                    
                    % 重新开始处理
                    processVideo();
                else
                    % 切换暂停状态
                    isPaused = ~isPaused;
                    if isPaused
                        fprintf('已暂停\n');
                        set(progressText, 'String', ...
                            sprintf('阈值：%.3f | 已暂停 | 按任意键继续', threshold));
                        
                        % 暂停音频
                        if hasAudio && isplaying(audioPlayer)
                            pause(audioPlayer);
                        end
                    else
                        fprintf('继续播放...\n');
                        set(progressText, 'String', '继续播放中...');
                        
                        % 继续音频
                        if hasAudio && ~isplaying(audioPlayer)
                            resume(audioPlayer);
                        end
                    end
                end
        end
    end

    %% 16.自动启动视频处理
    fprintf('正在启动视频处理...\n');
    t = timer('ExecutionMode', 'singleShot', 'StartDelay', 0.5);
    t.TimerFcn = @(~,~) processVideo();
    start(t);
    
    % 等待控制窗口关闭
    fprintf('等待用户操作...\n');
    waitfor(figControl);

    % 确保关闭所有窗口并停止音频
    if hasAudio && isplaying(audioPlayer)
        stop(audioPlayer);
    end
    
    close all;
    fprintf('程序结束\n');
end