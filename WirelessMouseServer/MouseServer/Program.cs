using System;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Windows.Forms;
using Fleck; // for WebSocketServer


class Program
{
    // Windows API
    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);

    const uint MOUSEEVENTF_MOVE = 0x0001;
    const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
    const uint MOUSEEVENTF_LEFTUP = 0x0004;
    const uint MOUSEEVENTF_RIGHTDOWN = 0x0008;
    const uint MOUSEEVENTF_RIGHTUP = 0x0010;
    const uint MOUSEEVENTF_WHEEL = 0x0800;

    static void Main()
    {
        Console.WriteLine("Starting WebSocket Mouse Server...");

        var server = new WebSocketServer("ws://0.0.0.0:5000"); // free port
        server.Start(socket =>
        {
            socket.OnOpen = () => Console.WriteLine("Client connected");
            socket.OnClose = () => Console.WriteLine("Client disconnected");
            socket.OnMessage = msg => HandleMessage(msg);
        });

        Console.WriteLine("Server running on ws://<your_ip>:5000");
        Console.WriteLine("Press Enter to exit...");
        Console.ReadLine();
    }

static void HandleMessage(string msg)
{
    try
    {
        var jsonDoc = JsonDocument.Parse(msg);
        var root = jsonDoc.RootElement;

        if (!root.TryGetProperty("type", out JsonElement typeElement))
            return;

        string type = typeElement.GetString();

        switch (type)
        {
            case "MOVE":
                double dx = root.GetProperty("dx").GetDouble();
                double dy = root.GetProperty("dy").GetDouble();
                MoveCursor(dx, dy);
                break;

            case "CLICK":
                mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
                mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
                break;

            case "DOUBLE_CLICK":
                mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
                mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
                mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
                mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
                break;

            case "RIGHT_CLICK":
                mouse_event(MOUSEEVENTF_RIGHTDOWN, 0, 0, 0, UIntPtr.Zero);
                mouse_event(MOUSEEVENTF_RIGHTUP, 0, 0, 0, UIntPtr.Zero);
                break;

            case "SCROLL":
                double dyScroll = root.GetProperty("dy").GetDouble();
                mouse_event(MOUSEEVENTF_WHEEL, 0, 0, (uint)dyScroll, UIntPtr.Zero);
                break;
        }
    }
    catch (Exception ex)
    {
        Console.WriteLine("Error parsing message: " + ex.Message);
    }
}

    static void MoveCursor(double dx, double dy)
{
    // Instead of SetCursorPos, use relative movement
    int moveX = (int)dx;
    int moveY = (int)dy;

    if (moveX != 0 || moveY != 0)
        mouse_event(MOUSEEVENTF_MOVE, (uint)moveX, (uint)moveY, 0, UIntPtr.Zero);
}

}
