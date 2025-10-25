# Orb Agent 四种发现后端详解

## 📊 四种后端对比总览

| 特性 | Network Discovery | Device Discovery | SNMP Discovery | Worker |
|------|------------------|------------------|----------------|--------|
| **底层技术** | Nmap 扫描器 | NAPALM 驱动 | SNMP 协议 | 自定义 Python |
| **需要凭证** | ❌ 否 | ✅ 是 (SSH) | ⚠️ Community String | 取决于实现 |
| **连接方式** | ICMP/TCP/UDP | SSH | SNMP (UDP 161) | 自定义 |
| **扫描速度** | ⚡ 快速 | 🐢 较慢 | ⚡ 快速 | 取决于实现 |
| **信息深度** | 浅层 | 深层 | 中等 | 取决于实现 |
| **设备支持** | 所有 IP 设备 | 支持 SSH 的网络设备 | 支持 SNMP 的设备 | 无限制 |
| **主要用途** | IP 地址发现 | 配置采集 | 监控和库存 | 扩展功能 |

---

## 1️⃣ Network Discovery (网络发现)

### 📝 简介
Network Discovery 后端是 Nmap 扫描器的包装器，通过直接探测网络来识别和摄取网络配置，如活动的 IP 地址。

### 🔧 工作原理
- 使用 ICMP ping、TCP SYN 扫描、UDP 探测
- 基于强大的 Nmap 引擎
- 无需设备凭证
- 快速扫描整个网络段

### 💡 能发现什么
✅ **可以发现:**
- 活动的 IP 地址
- 开放的端口和服务
- MAC 地址
- 主机名（DNS 解析）
- 响应时间

❌ **无法发现:**
- 设备详细配置
- 接口信息
- 设备型号/序列号
- VLAN 配置
- 路由表信息

### 📋 配置示例

```yaml
orb:
  config_manager:
    active: local
  
  backends:
    network_discovery:
      # 可选配置
      host: 0.0.0.0
      port: 8073
      log_level: INFO
  
  common:
    diode:
      target: grpc://localhost:8080/diode
      client_id: diode-ingest
      client_secret: ${DIODE_CLIENT_SECRET}
      agent_name: network_scanner
  
  policies:
    network_discovery:
      office_scan:
        config:
          schedule: "0 */4 * * *"  # 每4小时
          timeout: 5               # 超时时间（秒）
          defaults:
            description: "Office network discovery"
            tags: ["network-scan", "orb"]
        scope:
          targets:
            - "192.168.1.0/24"      # 子网
            - "10.0.0.1-10.0.0.50"  # IP 范围
            - "172.16.1.100"        # 单个 IP
            - "gateway.company.com" # 主机名
          fast_mode: true           # 快速扫描模式
          max_retries: 0            # 重试次数
```

### 🎯 使用场景
- **初步网络盘点**: 快速了解网络中有哪些活动设备
- **IP 地址管理**: 发现未使用的 IP 或 IP 冲突
- **网络变更检测**: 定期扫描检测新设备
- **无凭证扫描**: 无法获取设备凭证时的替代方案

### ⚡ 优势
- 无需任何设备凭证
- 扫描速度快
- 支持大规模网络扫描
- 对设备无侵入性

### ⚠️ 局限性
- 信息有限，只能发现基本网络层信息
- 无法获取设备配置
- 可能被防火墙或 IPS 阻止
- 无法识别设备类型和型号

---

## 2️⃣ Device Discovery (设备发现)

### 📝 简介
Device Discovery 后端使用 NAPALM 驱动程序，直接探测网络设备以捕获设备详细信息和配置。

### 🔧 工作原理
- 通过 SSH 连接到网络设备
- 使用 NAPALM 标准化 API
- 支持多厂商设备
- 获取运行配置和状态信息

### 💡 能发现什么
✅ **可以发现:**
- **设备信息**: 型号、序列号、固件版本
- **接口配置**: 所有接口的详细信息
- **IP 配置**: IP 地址、子网掩码、网关
- **VLAN 信息**: VLAN ID、名称、配置
- **路由表**: 静态和动态路由
- **ARP 表**: MAC 地址映射
- **LLDP/CDP**: 邻居设备信息
- **完整配置**: running-config

❌ **无法发现:**
- 不支持 SSH 的设备
- 非网络设备（服务器、PC）

### 📋 配置示例

```yaml
orb:
  config_manager:
    active: local
  
  backends:
    device_discovery:
      # 可选配置
      host: 0.0.0.0
      port: 8071
      log_level: INFO
  
  common:
    diode:
      target: grpc://localhost:8080/diode
      client_id: diode-ingest
      client_secret: ${DIODE_CLIENT_SECRET}
      agent_name: device_scanner
  
  policies:
    device_discovery:
      core_infrastructure:
        config:
          schedule: "0 */8 * * *"  # 每8小时
          defaults:
            site: Main_Datacenter
            role: Core_Router
            status: Active
        scope:
          # Cisco IOS 设备
          - driver: ios
            hostname: 192.168.1.1
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
            optional_args:
              secret: ${ENABLE_PASSWORD}  # enable 密码
          
          # Cisco Nexus 设备
          - driver: nxos
            hostname: 192.168.1.2
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
          
          # Arista EOS 设备
          - driver: eos
            hostname: 192.168.1.3
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
            optional_args:
              transport: https
          
          # Juniper Junos 设备
          - driver: junos
            hostname: 192.168.1.4
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
          
          # 使用 SSH 密钥
          - driver: ios
            hostname: 192.168.1.5
            username: automation
            optional_args:
              key_file: /opt/orb/keys/id_rsa
```

### 🎯 使用场景
- **详细库存**: 完整的设备配置和状态信息
- **配置备份**: 定期备份设备配置
- **合规审计**: 检查配置是否符合标准
- **变更检测**: 与 NetBox Assurance 配合检测配置漂移

### ⚡ 优势
- 获取深度设备信息
- 标准化多厂商 API
- 支持主流网络设备
- 数据准确可靠

### ⚠️ 局限性
- 必须有设备 SSH 凭证
- 扫描速度较慢
- 需要设备支持 SSH
- 可能受设备性能影响

### 🔌 支持的驱动

| 厂商 | 驱动 | 操作系统 | 状态 |
|------|------|---------|------|
| Cisco | `ios` | IOS/IOS-XE | ✅ 完全支持 |
| Cisco | `nxos` | NX-OS | ✅ 完全支持 |
| Cisco | `iosxr` | IOS-XR | ✅ 完全支持 |
| Arista | `eos` | EOS | ✅ 完全支持 |
| Juniper | `junos` | Junos OS | ✅ 完全支持 |
| Palo Alto | `panos` | PAN-OS | ✅ 完全支持 |
| Nokia | `srl` | SR Linux | ✅ 完全支持 |
| Dell | `dellos10` | OS10 | ⚠️ 社区支持 |

完整列表: https://napalm.readthedocs.io/en/latest/support/

---

## 3️⃣ SNMP Discovery (SNMP 发现)

### 📝 简介
SNMP Discovery 使用 SNMP 协议进行设备发现，为无法通过 SSH 访问的传统设备提供发现能力。

### 🔧 工作原理
- 使用 SNMP v1/v2c/v3 协议
- 通过 UDP 161 端口通信
- 查询设备 MIB (Management Information Base)
- 支持 community string 或 SNMPv3 认证

### 💡 能发现什么
✅ **可以发现:**
- **系统信息**: 型号、序列号、位置
- **接口信息**: 接口列表、状态、速率
- **IP 地址**: 设备 IP 配置
- **性能指标**: CPU、内存、温度
- **SNMP 支持的所有 OID 信息**

❌ **无法发现:**
- 完整的设备配置（不如 SSH 详细）
- 复杂的路由信息
- 详细的安全配置

### 📋 配置示例

```yaml
orb:
  config_manager:
    active: local
  
  backends:
    snmp_discovery:
      # 可选配置
      host: 0.0.0.0
      port: 8074
      log_level: INFO
  
  common:
    diode:
      target: grpc://localhost:8080/diode
      client_id: diode-ingest
      client_secret: ${DIODE_CLIENT_SECRET}
      agent_name: snmp_scanner
  
  policies:
    snmp_discovery:
      network_devices:
        config:
          schedule: "0 */6 * * *"  # 每6小时
          defaults:
            site: Remote_Office
            status: Active
        scope:
          # SNMPv2c 示例
          - hostname: 192.168.2.1
            version: v2c
            community: public
            port: 161
            timeout: 5
            retries: 3
          
          # SNMPv3 示例（更安全）
          - hostname: 192.168.2.2
            version: v3
            security_level: authPriv
            username: snmp_user
            auth_protocol: SHA
            auth_password: ${SNMP_AUTH_PASSWORD}
            priv_protocol: AES
            priv_password: ${SNMP_PRIV_PASSWORD}
            port: 161
          
          # 批量扫描
          - targets:
              - "192.168.2.0/24"
            version: v2c
            community: ${SNMP_COMMUNITY}
```

### 🎯 使用场景
- **传统设备发现**: 不支持 SSH 的老旧设备
- **监控数据采集**: 实时性能指标
- **无 SSH 访问**: 安全策略禁止 SSH 的环境
- **多厂商混合**: SNMP 几乎所有设备都支持

### ⚡ 优势
- 支持范围最广（几乎所有网络设备）
- 无需 SSH 访问
- 轻量级协议
- 可获取实时监控数据

### ⚠️ 局限性
- 信息深度不如 SSH
- SNMPv1/v2c 安全性差
- 可能被防火墙阻止
- 需要正确的 community string 或凭证

---

## 4️⃣ Worker (自定义工作器)

### 📝 简介
Worker 后端允许运行自定义实现作为 Orb Agent 的一部分，可以摄取 Diode Python SDK 支持的任何实体。

### 🔧 工作原理
- 使用 Python 编写自定义发现逻辑
- 集成到 Orb Agent 框架
- 通过 Diode SDK 发送数据
- 完全可编程和扩展

### 💡 能做什么
✅ **使用场景:**
- 集成第三方 API（云服务商、监控系统）
- 自定义数据转换和处理
- 实现特殊的发现逻辑
- 连接不支持的设备或系统
- 数据清洗和标准化

### 📋 配置示例

```yaml
orb:
  config_manager:
    active: local
  
  backends:
    worker:
      # 可选配置
      host: 0.0.0.0
      port: 8071
      log_level: INFO
  
  common:
    diode:
      target: grpc://localhost:8080/diode
      client_id: diode-ingest
      client_secret: ${DIODE_CLIENT_SECRET}
      agent_name: custom_worker
  
  policies:
    worker:
      # 自定义云资源发现
      aws_discovery:
        config:
          package: aws_worker          # 自定义 Python 包名
          schedule: "0 */12 * * *"     # 每12小时
          custom_config:
            aws_region: us-east-1
            aws_access_key: ${AWS_ACCESS_KEY}
            aws_secret_key: ${AWS_SECRET_KEY}
        scope:
          resources:
            - ec2
            - vpc
            - security_groups
      
      # 自定义 API 集成
      monitoring_integration:
        config:
          package: monitoring_worker
          schedule: "0 * * * *"        # 每小时
          custom_config:
            api_endpoint: https://monitoring.company.com/api
            api_token: ${MONITORING_TOKEN}
        scope:
          data_types:
            - devices
            - interfaces
            - metrics
```

### 📦 创建自定义 Worker

#### 1. Worker 包结构
```
/local/orb/
├── agent.yaml
├── workers.txt              # Worker 依赖列表
├── my-worker/
│   ├── __init__.py
│   ├── worker.py           # 主要逻辑
│   └── requirements.txt
└── nbl-custom-worker-1.0.2.tar.gz
```

#### 2. Worker 代码示例
```python
# worker.py
from diode_sdk_python import DiodeClient, Device, Interface

class CustomWorker:
    def __init__(self, config):
        self.config = config
        self.diode_client = DiodeClient(
            target=config['diode_target'],
            api_key=config['api_key']
        )
    
    def discover(self, scope):
        """自定义发现逻辑"""
        devices = []
        
        # 你的自定义逻辑
        for target in scope.get('targets', []):
            device_info = self.fetch_device_info(target)
            
            device = Device(
                name=device_info['name'],
                device_type=device_info['type'],
                site=device_info['site'],
                status='active'
            )
            devices.append(device)
        
        # 发送到 Diode
        self.diode_client.ingest(devices)
        return devices
    
    def fetch_device_info(self, target):
        """从你的数据源获取信息"""
        # 实现你的数据获取逻辑
        pass
```

#### 3. workers.txt 示例
```
# 列出所有需要安装的 worker 包
/opt/orb/my-worker/nbl-custom-worker-1.0.2.tar.gz
requests>=2.28.0
boto3>=1.26.0
```

#### 4. Docker 启动
```bash
docker run -d --net=host \
  -v ${PWD}:/opt/orb/ \
  -e DIODE_CLIENT_SECRET \
  -e INSTALL_WORKERS_PATH=/opt/orb/workers.txt \
  netboxlabs/orb-agent:latest run -c /opt/orb/agent.yaml
```

### 🎯 使用场景
- **云资源发现**: AWS、Azure、GCP 等
- **容器发现**: Kubernetes、Docker
- **API 集成**: 第三方系统集成
- **数据转换**: 自定义数据格式转换
- **特殊协议**: 不常见的协议支持

### ⚡ 优势
- 完全可定制
- 无限制的集成可能性
- 使用熟悉的 Python
- 复用 Diode SDK

### ⚠️ 局限性
- 需要编程知识
- 需要维护自定义代码
- 调试可能较复杂
- 性能取决于实现

---

## 🎭 实战：混合使用多种后端

### 场景 1: 全面网络发现

```yaml
orb:
  config_manager:
    active: local
  
  backends:
    network_discovery:   # 快速扫描
    device_discovery:    # 详细信息
    snmp_discovery:      # 传统设备
  
  common:
    diode:
      target: grpc://localhost:8080/diode
      client_id: diode-ingest
      client_secret: ${DIODE_CLIENT_SECRET}
      agent_name: comprehensive_agent
  
  policies:
    # 第一步: 网络扫描找出所有活动 IP
    network_discovery:
      quick_scan:
        config:
          schedule: "0 */2 * * *"  # 每2小时快速扫描
          timeout: 3
        scope:
          targets:
            - "192.168.0.0/16"
            - "10.0.0.0/8"
    
    # 第二步: 对已知网络设备进行深度发现
    device_discovery:
      managed_devices:
        config:
          schedule: "0 */8 * * *"  # 每8小时详细扫描
          defaults:
            site: HQ
        scope:
          # 核心交换机
          - driver: nxos
            hostname: 192.168.1.1
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
          
          # 路由器
          - driver: ios
            hostname: 192.168.1.2
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
    
    # 第三步: SNMP 扫描无法 SSH 的设备
    snmp_discovery:
      legacy_devices:
        config:
          schedule: "0 */12 * * *"  # 每12小时
        scope:
          - targets:
              - "192.168.100.0/24"  # 老旧设备网段
            version: v2c
            community: ${SNMP_COMMUNITY}
```

### 场景 2: 混合环境（本地 + 云）

```yaml
orb:
  backends:
    device_discovery:  # 本地设备
    worker:           # 云资源
  
  policies:
    device_discovery:
      on_prem:
        config:
          schedule: "0 */6 * * *"
        scope:
          - driver: ios
            hostname: 192.168.1.1
            username: ${DEVICE_USERNAME}
            password: ${DEVICE_PASSWORD}
    
    worker:
      cloud_resources:
        config:
          package: aws_worker
          schedule: "0 */12 * * *"
          custom_config:
            regions: [us-east-1, us-west-2]
        scope:
          resources:
            - ec2
            - vpc
```

---

## 🔍 如何选择合适的后端？

### 决策树

```
开始
 │
 ├─ 只需要 IP 地址信息？
 │   └─ ✅ 使用 Network Discovery
 │
 ├─ 需要完整设备配置？
 │   ├─ 设备支持 SSH？
 │   │   └─ ✅ 使用 Device Discovery
 │   └─ 只支持 SNMP？
 │       └─ ✅ 使用 SNMP Discovery
 │
 ├─ 需要集成外部系统？
 │   └─ ✅ 使用 Worker
 │
 └─ 需要全面覆盖？
     └─ ✅ 组合多个后端
```

### 快速参考

| 需求 | 推荐后端 | 原因 |
|-----|---------|------|
| 快速 IP 盘点 | Network Discovery | 速度快，无需凭证 |
| 设备配置备份 | Device Discovery | 信息最详细 |
| 传统设备监控 | SNMP Discovery | 兼容性最好 |
| 云资源发现 | Worker | 高度定制化 |
| 合规审计 | Device Discovery | 获取完整配置 |
| 大规模扫描 | Network Discovery | 高性能 |
| 混合环境 | 组合使用 | 各取所长 |

---

## 📊 性能对比

### 扫描 /24 网段（256 IP）

| 后端 | 平均时间 | 资源消耗 | 信息量 |
|-----|---------|---------|-------|
| Network Discovery | 2-5 分钟 | 低 | ⭐ |
| Device Discovery | 15-30 分钟 | 中 | ⭐⭐⭐⭐⭐ |
| SNMP Discovery | 5-10 分钟 | 低 | ⭐⭐⭐ |
| Worker | 取决于实现 | 取决于实现 | 取决于实现 |

---

## 🛠️ 故障排查

### Network Discovery
```bash
# 测试网络连通性
ping 192.168.1.1

# 检查防火墙规则
iptables -L | grep -E "ICMP|8073"

# 查看日志
docker logs orb-agent | grep "network_discovery"
```

### Device Discovery
```bash
# 测试 SSH 连接
ssh admin@192.168.1.1

# 检查 NAPALM 支持
python3 -c "from napalm import get_network_driver; driver = get_network_driver('ios'); print('OK')"

# 查看详细错误
docker logs orb-agent | grep "device_discovery" | grep -i error
```

### SNMP Discovery
```bash
# 测试 SNMP
snmpwalk -v2c -c public 192.168.1.1 system

# 检查端口
nc -zuv 192.168.1.1 161

# 查看日志
docker logs orb-agent | grep "snmp_discovery"
```

### Worker
```bash
# 检查 Worker 包安装
docker exec orb-agent pip list | grep worker

# 查看 Worker 日志
docker logs orb-agent | grep "worker"

# 测试自定义代码
docker exec orb-agent python -c "import your_worker"
```

---

## 📚 总结

- **Network Discovery**: 快速 IP 扫描，无需凭证
- **Device Discovery**: 深度设备信息，需要 SSH
- **SNMP Discovery**: 广泛兼容，适合传统设备
- **Worker**: 无限可能，自定义任何逻辑

选择合适的后端或组合使用，可以构建完整的网络发现解决方案！
